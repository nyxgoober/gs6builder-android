#!/usr/bin/env python3
"""Turns the generated Flutter Android project into one that runs the Python core.

Run from anywhere, after ``flutter create --platforms=android ...`` and ``./sync.sh``::

    python flutter/android_overlay/apply.py --wheels <folder with the Android wheels>

It never guesses silently: when the generated Gradle files do not look the way it expects, it
stops and says which file and what it was looking for.

What it does
  * Gradle: adds the Chaquopy plugin (Python 3.13, arm64-v8a only, minSdk 29), points its pip
    at the Android wheels, and keeps the native libraries extractable (ffmpeg is run as a
    process, so its files must exist on disk).
  * Manifest: the launcher label ("Hyoshi"), INTERNET (release builds have none by default: imports and the update check need
    it), extractNativeLibs and largeHeap, as the previous app had.
  * Kotlin: replaces MainActivity and adds HyoshiHost + FfmpegBinaries.
  * Sources: core/ (hyoshi, gs6_api, the fmod shim, the synced upstream modules) flattened into
    the app's python folder; the base bundles into assets; ffmpeg into jniLibs.
"""

from __future__ import annotations

import argparse
import glob
import os
import re
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FLUTTER = os.path.normpath(os.path.join(HERE, ".."))
CORE = os.path.normpath(os.path.join(FLUTTER, "..", "core"))

CHAQUOPY_VERSION = "17.0.0"  # keep in step with what the project last built with
PYTHON_VERSION = "3.13"      # must match the cibuildwheel target in android-wheels.yml
APP_NAME = "Hyoshi"          # the name users see; the project/package name stays lowercase
MIN_SDK = 29                 # MediaStore.Downloads needs no storage permission from here up

sys.path.insert(0, HERE)


def die(message: str) -> None:
    raise SystemExit(f"apply.py: {message}")


def read(path: str) -> str:
    with open(path, encoding="utf-8") as f:
        return f.read()


def write(path: str, text: str) -> None:
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def sub_once(text: str, pattern: str, repl: str, where: str, what: str, flags: int = re.M) -> str:
    new, n = re.subn(pattern, repl, text, count=1, flags=flags)
    if n != 1:
        die(f"{where}: could not find {what} (pattern {pattern!r}); the Flutter template changed")
    return new


def patch_settings(android: str) -> str:
    path = os.path.join(android, "settings.gradle.kts")
    if not os.path.isfile(path):
        die(f"{path} not found (only the Kotlin DSL template is supported)")
    text = read(path)
    agp = re.search(r'id\("com\.android\.application"\)\s+version\s+"([^"]+)"', text)
    if not agp:
        die(f'{path}: no id("com.android.application") version "..." line in the plugins block')
    if "com.chaquo.python" not in text:
        text = sub_once(
            text, r'^(\s*)(id\("com\.android\.application"\)[^\n]*\n)',
            rf'\1\2\1id("com.chaquo.python") version "{CHAQUOPY_VERSION}" apply false\n',
            path, "the com.android.application plugin line")
        write(path, text)
    return agp.group(1)


def patch_app_gradle(android: str) -> None:
    path = os.path.join(android, "app", "build.gradle.kts")
    if not os.path.isfile(path):
        die(f"{path} not found")
    text = read(path)
    if "com.chaquo.python" in text:
        print("app/build.gradle.kts: already patched")
        return
    text = sub_once(text, r'^(\s*)(id\("com\.android\.application"\)[^\n]*\n)',
                    r'\1\2\1id("com.chaquo.python")\n', path, "the com.android.application plugin line")
    text = sub_once(text, r"^(\s*)minSdk\s*=\s*[^\n]+",
                    rf'\1minSdk = {MIN_SDK}\n\1ndk {{ abiFilters += listOf("arm64-v8a") }}',
                    path, "the minSdk line in defaultConfig")
    text = sub_once(text, r"^android\s*\{\n",
                    "android {\n    packaging { jniLibs { useLegacyPackaging = true } }\n",
                    path, "the android { block")
    text = text.rstrip("\n") + f'''

// Flutter's Gradle plugin adds armeabi-v7a/x86 to the debug variant even for a release build, and
// Chaquopy rejects any ABI Python {PYTHON_VERSION} lacks. Strip them once the DSL is final.
androidComponents {{
    finalizeDsl {{ ext ->
        val keep = setOf("arm64-v8a")
        ext.defaultConfig.ndk.abiFilters.retainAll(keep)
        ext.buildTypes.forEach {{ it.ndk.abiFilters.retainAll(keep) }}
    }}
}}

chaquopy {{
    defaultConfig {{
        version = "{PYTHON_VERSION}"
        buildPython("python3")
        extractPackages("archspec")   // archspec reads ../json/cpu/*.json via __file__, so it must live on disk
        pip {{
            options("--find-links", rootProject.file("wheels").absolutePath)
            install("-r", "requirements-android.txt")
        }}
    }}
}}
'''
    write(path, text)


def patch_properties(android: str, agp_version: str) -> None:
    path = os.path.join(android, "gradle.properties")
    text = read(path) if os.path.isfile(path) else ""
    additions = []
    # Chaquopy still needs the classic Kotlin plugin and the old android {} DSL under AGP 9
    # (both opt-outs go away in AGP 10).
    if int(agp_version.split(".")[0]) >= 9:
        for line in ("android.builtInKotlin=false", "android.newDsl=false"):
            if line not in text:
                additions.append(line)
    if additions:
        write(path, text.rstrip("\n") + "\n" + "\n".join(additions) + "\n")


def patch_manifest(android: str) -> None:
    path = os.path.join(android, "app", "src", "main", "AndroidManifest.xml")
    text = read(path)
    if "android.permission.INTERNET" not in text:
        text = sub_once(text, r"^(\s*)<application",
                        r'\1<uses-permission android:name="android.permission.INTERNET" />\n\1<application',
                        path, "the <application element")
    # flutter create labels the app with the lowercase project name.
    text = re.sub(r'android:label="[^"]*"', f'android:label="{APP_NAME}"', text, count=1)
    for attr in ("extractNativeLibs", "largeHeap"):
        if f"android:{attr}" not in text:
            text = sub_once(text, r"<application", f'<application\n        android:{attr}="true"',
                            path, "the <application element")
    write(path, text)


def install_kotlin(android: str) -> None:
    namespace = re.search(r'namespace\s*=\s*"([^"]+)"', read(os.path.join(android, "app", "build.gradle.kts")))
    if not namespace:
        die("app/build.gradle.kts has no namespace")
    kotlin_dir = os.path.join(android, "app", "src", "main", "kotlin", *namespace.group(1).split("."))
    os.makedirs(kotlin_dir, exist_ok=True)
    for stale in glob.glob(os.path.join(kotlin_dir, "MainActivity.*")):
        os.remove(stale)
    java_dir = os.path.join(android, "app", "src", "main", "java")
    for stale in glob.glob(os.path.join(java_dir, "**", "MainActivity.*"), recursive=True):
        os.remove(stale)
    for src in sorted(glob.glob(os.path.join(HERE, "kotlin", "*.kt"))):
        text = re.sub(r"^package .*$", f"package {namespace.group(1)}", read(src), count=1, flags=re.M)
        write(os.path.join(kotlin_dir, os.path.basename(src)), text)


def stage_python(android: str, wheels: str) -> None:
    app = os.path.join(android, "app")
    upstream = os.path.join(CORE, "upstream")
    if not os.path.isfile(os.path.join(upstream, "encode.py")):
        die("core/upstream is missing: run ./sync.sh first")

    py = os.path.join(app, "src", "main", "python")
    shutil.rmtree(py, ignore_errors=True)
    os.makedirs(py)
    shutil.copytree(os.path.join(CORE, "hyoshi"), os.path.join(py, "hyoshi"),
                    ignore=shutil.ignore_patterns("__pycache__", "*.pyc"))
    shutil.copy(os.path.join(CORE, "gs6_api.py"), py)
    for source in glob.glob(os.path.join(CORE, "shims", "*.py")) + glob.glob(os.path.join(upstream, "*.py")):
        shutil.copy(source, py)

    assets = os.path.join(app, "src", "main", "assets", "bases")
    shutil.rmtree(assets, ignore_errors=True)
    shutil.copytree(os.path.join(upstream, "bases"), assets)

    jni = os.path.join(app, "src", "main", "jniLibs", "arm64-v8a")
    shutil.rmtree(jni, ignore_errors=True)
    shutil.copytree(os.path.join(HERE, "jniLibs", "arm64-v8a"), jni)

    shutil.copy(os.path.join(CORE, "requirements", "android.txt"), os.path.join(app, "requirements-android.txt"))

    target = os.path.join(android, "wheels")
    shutil.rmtree(target, ignore_errors=True)
    os.makedirs(target)
    found = glob.glob(os.path.join(wheels, "**", "*.whl"), recursive=True)
    if not found:
        die(f"no .whl files under {wheels}")
    for wheel in found:
        shutil.copy(wheel, target)
    import patch_unitypy
    patch_unitypy.patch(target)
    print(f"staged {len(found)} wheels, {len(os.listdir(py))} python entries")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawTextHelpFormatter)
    ap.add_argument("--wheels", required=True, help="folder holding the Android wheels (searched recursively)")
    ap.add_argument("--android", default=os.path.join(FLUTTER, "android"), help="the generated android/ folder")
    args = ap.parse_args()

    android = os.path.abspath(args.android)
    if not os.path.isdir(android):
        die(f"{android} does not exist: run flutter create --platforms=android first")

    agp = patch_settings(android)
    patch_app_gradle(android)
    patch_properties(android, agp)
    patch_manifest(android)
    install_kotlin(android)
    stage_python(android, os.path.abspath(args.wheels))
    print(f"android project ready (AGP {agp}, Chaquopy {CHAQUOPY_VERSION}, Python {PYTHON_VERSION})")


if __name__ == "__main__":
    main()
