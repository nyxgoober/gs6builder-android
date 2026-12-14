#!/usr/bin/env python3
"""Shows "Hyoshi" instead of the lowercase project name on desktop.

    python flutter/tool/apply_desktop_name.py --platform windows|linux

Run after ``flutter create --platforms=<platform>``. Only display strings change (window title,
Windows file properties); the executable stays ``hyoshi`` because CI and the bundler look for
that name. Stops with a message if a template no longer contains the strings it expects.
"""

from __future__ import annotations

import argparse
import os
import re

NAME = "Hyoshi"
FLUTTER = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

# file -> [(pattern, replacement)]
EDITS = {
    "windows": {
        "windows/runner/main.cpp": [(r'(window\.Create\(L)"hyoshi"', rf'\1"{NAME}"')],
        "windows/runner/Runner.rc": [
            (r'(VALUE "FileDescription",\s*)"hyoshi"', rf'\1"{NAME}"'),
            (r'(VALUE "InternalName",\s*)"hyoshi"', rf'\1"{NAME}"'),
            (r'(VALUE "ProductName",\s*)"hyoshi"', rf'\1"{NAME}"'),
        ],
    },
    "linux": {
        "linux/runner/my_application.cc": [
            (r'(gtk_header_bar_set_title\(header_bar,\s*)"hyoshi"', rf'\1"{NAME}"'),
            (r'(gtk_window_set_title\(window,\s*)"hyoshi"', rf'\1"{NAME}"'),
        ],
    },
}


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--platform", choices=sorted(EDITS), required=True)
    args = ap.parse_args()
    for rel, edits in EDITS[args.platform].items():
        path = os.path.join(FLUTTER, rel)
        if not os.path.isfile(path):
            raise SystemExit(f"{path} not found: run flutter create --platforms={args.platform} first")
        with open(path, encoding="utf-8", newline="") as f:
            text = f.read()
        changed = 0
        for pattern, repl in edits:
            text, n = re.subn(pattern, repl, text)
            changed += n
        if changed == 0 and NAME not in text:
            raise SystemExit(f"{rel}: found none of the lowercase names to replace; the Flutter template changed")
        with open(path, "w", encoding="utf-8", newline="") as f:
            f.write(text)
        print(f"{rel}: {changed} replaced")


if __name__ == "__main__":
    main()
