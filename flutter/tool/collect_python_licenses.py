#!/usr/bin/env python3
"""Regenerates the Python/native entries of the Licenses page.

    python flutter/tool/bundle_desktop_python.py ...        # or any site-packages with the wheels
    python flutter/tool/collect_python_licenses.py --site-packages <bundle>/python-packages

Writes
    flutter/third_party/python/licenses.json    texts, loaded lazily by the Licenses page
    flutter/lib/app/python_licenses.g.dart      the package names, so the page can group them

Each package contributes the license files its own wheel ships, verbatim. Run it again when
core/requirements change, and commit the result.
"""

from __future__ import annotations

import argparse
import importlib.metadata as md
import json
import os
import sys
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
FLUTTER = os.path.normpath(os.path.join(HERE, ".."))
RAW = "https://raw.githubusercontent.com"
GPL3_ASSET = "third_party/mornye/COPYING"  # already bundled; appended instead of copied again

# (distribution, where it is bundled, home page). Order is the order shown to nobody:
# the page sorts by name.
PACKAGES = [
    ("UnityPy", "Android and desktop", "https://github.com/K0lb3/UnityPy"),
    ("tpk_ar", "Android and desktop", "https://github.com/K0lb3/tpk_ar"),
    ("texture2ddecoder", "Android and desktop", "https://github.com/K0lb3/texture2ddecoder"),
    ("etcpak", "Android and desktop", "https://github.com/K0lb3/etcpak"),
    ("astc-encoder-py", "Android and desktop", "https://github.com/K0lb3/astc-encoder-py"),
    ("brotli", "Android and desktop", "https://github.com/google/brotli"),
    ("lz4", "Android and desktop", "https://github.com/python-lz4/python-lz4"),
    ("Pillow", "Android and desktop", "https://github.com/python-pillow/Pillow"),
    ("rg-converters", "Android and desktop", "https://pypi.org/project/rg-converters/"),
    ("archspec", "Android and desktop", "https://github.com/archspec/archspec"),
    ("attrs", "Android and desktop", "https://www.attrs.org/"),
    ("fsspec", "Android and desktop", "https://github.com/fsspec/filesystem_spec"),
    ("imageio-ffmpeg", "desktop", "https://github.com/imageio/imageio-ffmpeg"),
]

SEPARATOR = "\n\n----------------------------------------\n\n"


def fetch(url: str) -> str:
    with urllib.request.urlopen(url, timeout=60) as response:
        return response.read().decode("utf-8")


def license_files(dist: md.Distribution) -> list[tuple[str, str]]:
    out = []
    for f in dist.files or []:
        parts = f.parts
        if not parts[0].endswith(".dist-info"):
            continue
        name = parts[-1].upper()
        if name.startswith(("LICENSE", "COPYING", "NOTICE")):
            out.append((parts[-1], f.locate().read_text(encoding="utf-8", errors="replace")))
    return sorted(out)


def package_entry(name: str, bundled: str, home: str, site: str) -> dict:
    dist = md.Distribution.at(next(
        os.path.join(site, d) for d in os.listdir(site)
        if d.lower().replace("_", "-").startswith(name.lower().replace("_", "-") + "-")
        and d.endswith(".dist-info")
    ))
    files = license_files(dist)
    if not files:
        raise SystemExit(f"{name}: no license file in its wheel; write a static entry instead")
    head = f"{name} {dist.version}\n{home}\nBundled in: {bundled} builds."
    body = SEPARATOR.join(f"{fname}\n\n{text.strip()}" if len(files) > 1 else text.strip()
                          for fname, text in files)
    return {"packages": [name], "text": f"{head}\n\n{body}\n"}


def static_entries() -> list[dict]:
    cpython = fetch(f"{RAW}/python/cpython/3.13/LICENSE").strip()
    chaquopy = fetch(f"{RAW}/chaquo/chaquopy/master/LICENSE.txt").strip()
    agpl = fetch(f"{RAW}/UnknownSekai/GridlessSekai6/HEAD/LICENSE").strip()
    return [
        {"packages": ["Python (CPython)"], "text":
            "CPython 3.13\nhttps://www.python.org/\nBundled in: Android builds (inside Chaquopy) "
            f"and desktop builds (python-build-standalone).\n\n{cpython}\n"},
        {"packages": ["python-build-standalone"], "text":
            "python-build-standalone\nhttps://github.com/astral-sh/python-build-standalone\n"
            "Bundled in: desktop builds.\n\nThe desktop app ships a relocatable CPython built by this "
            "project. Those builds link C libraries such as OpenSSL, zlib, SQLite, libffi and xz, "
            "each under its own license; the project documents them at "
            "https://gregoryszorc.com/docs/python-build-standalone/main/ and distributes the "
            "corresponding sources and build scripts at the address above. CPython's own license "
            "is listed under \"Python (CPython)\".\n"},
        {"packages": ["Chaquopy"], "text":
            "Chaquopy\nhttps://github.com/chaquo/chaquopy\nBundled in: Android builds. It embeds "
            f"CPython in the app and installs the Python packages.\n\n{chaquopy}\n"},
        {"packages": ["cricodecs"], "text":
            "cricodecs 1.2.0\nhttps://github.com/Youjose/CriCodecs\nBundled in: Android and desktop "
            "builds.\n\nCriCodecs reads and writes the CRI Middleware ACB/AWB, USM, HCA and related "
            "formats. Its credits name vgmstream, VGAudio, bnnm and Nyagamon.\n\nThe package "
            "(version 1.2.0 on PyPI) and its repository publish no license file and declare no "
            "license in their metadata, so no license text can be shown here. Treat this entry as "
            "attribution only until the author states one.\n"},
        {"packages": ["FFmpeg (Android)"], "append": [GPL3_ASSET], "text":
            "FFmpeg, x264, x265 and the libraries beside them\nhttps://ffmpeg.org/\nBundled in: "
            "Android builds (libffmpeg_bin.so and the other lib*.so files).\n\nThese are the Termux "
            "packages for aarch64, configured with --enable-gpl --enable-version3 and linking "
            "libx264 and libx265; libavcodec reports \"GPL version 3 or later\". The combined work "
            "is therefore under the GNU General Public License v3 or later (text below). The "
            "corresponding source is available from https://ffmpeg.org/, https://www.videolan.org/"
            "developers/x264.html, https://www.videolan.org/developers/x265.html and the Termux "
            "package recipes at https://github.com/termux/termux-packages.\n"},
        {"packages": ["FFmpeg (desktop)"], "append": [GPL3_ASSET], "text":
            "FFmpeg\nhttps://ffmpeg.org/\nBundled in: desktop builds (inside the imageio-ffmpeg "
            "wheel).\n\nThe executable is the static build that the imageio-ffmpeg project "
            "distributes, configured with --enable-gpl --enable-version3. It is therefore under the "
            "GNU General Public License v3 or later (text below). Source: https://ffmpeg.org/ and "
            "the build recipes linked from https://github.com/imageio/imageio-ffmpeg.\n"},
        {"packages": ["GridlessSekai6 builder"], "text":
            "GridlessSekai6 custom chart builder\nhttps://github.com/UnknownSekai/GridlessSekai6\n"
            "Bundled in: all builds.\n\ncharts.py, encode.py, deps.py, untitledcharts.py, ccarchive.py "
            "and the base bundles are copied, unmodified, from mods/CUSTOM_CHARTS/builder by "
            "sync.sh at build time. gs6_api.py is a headless port of its main.py. The project "
            f"is licensed as follows.\n\n{agpl}\n"},
    ]


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawTextHelpFormatter)
    ap.add_argument("--site-packages", required=True,
                    help="a folder holding the installed wheels (the bundle's python-packages)")
    args = ap.parse_args()

    entries = [package_entry(n, b, h, args.site_packages) for n, b, h in PACKAGES] + static_entries()
    entries.sort(key=lambda e: e["packages"][0].lower())

    out = os.path.join(FLUTTER, "third_party", "python")
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, "licenses.json"), "w", encoding="utf-8") as f:
        json.dump(entries, f, ensure_ascii=False, indent=1)
        f.write("\n")

    names = [p for e in entries for p in e["packages"]]
    dart = os.path.join(FLUTTER, "lib", "app", "python_licenses.g.dart")
    with open(dart, "w", encoding="utf-8") as f:
        f.write("// GENERATED by tool/collect_python_licenses.py. Do not edit.\n\n")
        f.write("/// Package names of the entries in third_party/python/licenses.json.\n")
        f.write("const List<String> kPythonLicensePackages = <String>[\n")
        for n in names:
            f.write(f"  '{n}',\n")
        f.write("];\n")
    print(f"{len(entries)} entries -> {out}")
    for e in entries:
        print(f"  {e['packages'][0]:28} {len(e['text']):7} chars")


if __name__ == "__main__":
    sys.exit(main())
