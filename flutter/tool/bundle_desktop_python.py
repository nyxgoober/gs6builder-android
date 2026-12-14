#!/usr/bin/env python3
"""Puts a private Python (and everything the core needs) next to a built desktop app.

    python flutter/tool/bundle_desktop_python.py --platform linux   --dest flutter/build/linux/x64/release/bundle
    python flutter/tool/bundle_desktop_python.py --platform windows --dest flutter/build/windows/x64/runner/Release

Result, next to the Flutter executable::

    python/           a relocatable CPython (python-build-standalone)
    python-packages/  Pillow, UnityPy, rg-converters, cricodecs, ... as prebuilt wheels
    core/             hyoshi/, gs6_api.py, shims/, upstream/ (+ the base bundles)

Nothing is compiled: every package is installed with ``--only-binary=:all:`` from PyPI. The
app finds these three folders by their names (see lib/bridge/python_runtime.dart).
Run ./sync.sh first so core/upstream/ exists.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.request

REPO = "astral-sh/python-build-standalone"
TRIPLES = {
    "linux": "x86_64-unknown-linux-gnu",
    "windows": "x86_64-pc-windows-msvc",
}
HERE = os.path.dirname(os.path.abspath(__file__))
CORE = os.path.normpath(os.path.join(HERE, "..", "..", "core"))


def fetch(url: str) -> bytes:
    with urllib.request.urlopen(url, timeout=120) as response:
        return response.read()


def find_asset(platform: str, minor: str) -> tuple[str, str, str]:
    """(download url, file name, sha256) of the newest CPython ``minor`` build."""
    latest = json.loads(
        fetch(f"https://raw.githubusercontent.com/{REPO}/latest-release/latest-release.json")
    )
    tag, prefix = latest["tag"], latest["asset_url_prefix"]
    sums = fetch(f"{prefix}/SHA256SUMS").decode()
    pattern = re.compile(
        rf"^(?P<sha>[0-9a-f]{{64}})\s+(?P<name>cpython-(?P<ver>{re.escape(minor)}\.\d+)\+{tag}"
        rf"-{TRIPLES[platform]}-install_only_stripped\.tar\.gz)$",
        re.M,
    )
    found = [m for m in pattern.finditer(sums)]
    if not found:
        raise SystemExit(f"no CPython {minor} build for {platform} in python-build-standalone {tag}")
    best = max(found, key=lambda m: tuple(int(p) for p in m["ver"].split(".")))
    return f"{prefix}/{best['name']}", best["name"], best["sha"]


def python_exe(root: str, platform: str) -> str:
    return os.path.join(root, "python.exe" if platform == "windows" else os.path.join("bin", "python3"))


def run(cmd: list[str], **kwargs) -> None:
    print("+", " ".join(cmd), flush=True)
    subprocess.run(cmd, check=True, **kwargs)


def install_python(platform: str, minor: str, dest: str) -> str:
    url, name, sha = find_asset(platform, minor)
    print(f"python-build-standalone: {name}", flush=True)
    data = fetch(url)
    if hashlib.sha256(data).hexdigest() != sha:
        raise SystemExit(f"checksum mismatch for {name}")
    with tempfile.TemporaryDirectory() as tmp:
        archive = os.path.join(tmp, name)
        with open(archive, "wb") as f:
            f.write(data)
        with tarfile.open(archive) as tar:
            tar.extractall(tmp, filter="data")
        shutil.rmtree(os.path.join(dest, "python"), ignore_errors=True)
        shutil.move(os.path.join(tmp, "python"), os.path.join(dest, "python"))
    return python_exe(os.path.join(dest, "python"), platform)


def copy_core(dest: str) -> None:
    if not os.path.isfile(os.path.join(CORE, "upstream", "encode.py")):
        raise SystemExit("core/upstream is missing: run ./sync.sh first")
    target = os.path.join(dest, "core")
    shutil.rmtree(target, ignore_errors=True)
    shutil.copytree(
        CORE, target,
        ignore=shutil.ignore_patterns("__pycache__", "*.pyc", "tests", "requirements", ".pytest_cache"),
    )


def smoke_test(python: str, dest: str) -> None:
    """Start the bundled interpreter exactly as the app does and make it do real work."""
    env = dict(os.environ)
    env.pop("IMAGEIO_FFMPEG_EXE", None)  # the bundled binary must be found on its own
    env.update(
        PYTHONPATH=os.pathsep.join([os.path.join(dest, "core"), os.path.join(dest, "python-packages")]),
        PYTHONUTF8="1", PYTHONNOUSERSITE="1", PYTHONDONTWRITEBYTECODE="1",
    )
    scratch = tempfile.mkdtemp(prefix="hyoshi-smoke-")
    requests = [
        {"id": 1, "method": "init", "params": ["", "", scratch]},
        {"id": 2, "method": "new_project"},
        {"id": 3, "method": "versions"},
    ]
    out = subprocess.run(
        [python, "-X", "utf8", "-u", "-m", "hyoshi"],
        input="".join(json.dumps(r) + "\n" for r in requests),
        capture_output=True, text=True, encoding="utf-8", env=env, timeout=180,
    )
    replies = [json.loads(line) for line in out.stdout.splitlines()]
    if len(replies) != 3 or any("error" in r for r in replies):
        raise SystemExit(f"smoke test failed:\n{out.stdout}\n{out.stderr}")
    init, versions = replies[0]["result"], replies[2]["result"]
    missing = [k for k, v in versions["components"].items() if v == "not installed"]
    if missing:
        raise SystemExit(f"not installed in the bundle: {missing}")
    inside = os.path.realpath(dest)
    if not os.path.realpath(init["ffmpeg"]).startswith(inside):
        raise SystemExit(f"ffmpeg resolved outside the bundle: {init['ffmpeg']}")
    print(f"smoke test ok: Python {versions['python']}, ffmpeg {init['ffmpeg']}")
    print(json.dumps(versions["components"], indent=2))
    shutil.rmtree(scratch, ignore_errors=True)


def size_mb(path: str) -> float:
    total = 0
    for root, _dirs, files in os.walk(path):
        total += sum(os.path.getsize(os.path.join(root, f)) for f in files)
    return total / 1024 / 1024


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawTextHelpFormatter)
    ap.add_argument("--platform", choices=sorted(TRIPLES), required=True)
    ap.add_argument("--dest", required=True, help="the built app directory (next to the executable)")
    ap.add_argument("--python", default="3.13", help="CPython minor version (matches Android's)")
    args = ap.parse_args()

    dest = os.path.abspath(args.dest)
    if not os.path.isdir(dest):
        raise SystemExit(f"{dest} does not exist: build the app first")

    python = install_python(args.platform, args.python, dest)
    packages = os.path.join(dest, "python-packages")
    shutil.rmtree(packages, ignore_errors=True)
    run([
        python, "-m", "pip", "install", "--disable-pip-version-check", "--no-input",
        "--only-binary=:all:", "--no-deps", "--target", packages,
        "-r", os.path.join(CORE, "requirements", "desktop.txt"),
    ])
    copy_core(dest)
    smoke_test(python, dest)
    for name in ("python", "python-packages", "core"):
        print(f"  {name:16} {size_mb(os.path.join(dest, name)):7.1f} MB")


if __name__ == "__main__":
    sys.exit(main())
