# Third-party notices

## dynamic_color

- Package: `dynamic_color` (pub.dev), version `^2.1.0`
- License: Apache-2.0 (material.io)
- Reads wallpaper colors on Android 12+ and system accent colors on desktop,
  and provides `harmonized()` for Material schemes.

## file_picker

- Package: `file_picker` (pub.dev), version `^13.4.1`
- Used for native file pickers on the mobile UI.

## material_ui

- Package: `material_ui` (pub.dev), version `^1.12.0`
- Official Flutter Material design library, published by flutter.dev. Replaces
  `package:flutter/material.dart`, deprecated after Flutter 3.47.

## liquid_glass_widgets

- Package: `liquid_glass_widgets` (pub.dev), version `^1.25.2`
- License: MIT — Copyright (c) 2024–2026 Sebastian Degenaar
- Repository: https://github.com/sdegenaar/liquid_glass_widgets

Used for the shader-based liquid glass, `GlassScaffold`, `GlassAppBar` and
`GlassTabBar`. Its full license must be kept when distributing the app; see
the package's `LICENSE` and `THIRD_PARTY_NOTICES` files for its own upstream
credits (`liquid_glass_renderer`, `motor`, and the progressive-blur shader).

## Mornye

The Mornye project (https://github.com/mornyeapp/Mornye) was **read as a
reference only** by the Android app for techniques such as quantized blur
budgets and collapse-on-scroll chrome. It is LGPL-3.0-only with incorporated
GPLv3 terms, copyright 2026 zarzet. The Flutter app does include code derived
from it; see `flutter/docs/THIRD_PARTY.md`.

## Python backend

The Python core (`core/`) and what it bundles. The full license texts are on the app's
Licenses page (Backend); they are generated from the wheels themselves by
`flutter/tool/collect_python_licenses.py` and stored in `flutter/third_party/python/licenses.json`.

| Component | License | Where |
|---|---|---|
| GridlessSekai6 builder modules (`charts.py`, `encode.py`, `deps.py`, `untitledcharts.py`, `ccarchive.py`, base bundles) | AGPL-3.0 | Copied unmodified by `sync.sh`; `gs6_api.py` is a headless port of its `main.py` |
| CPython 3.13 | PSF-2.0 | Android (inside Chaquopy), desktop (python-build-standalone) |
| python-build-standalone | MPL-2.0 (build scripts); links OpenSSL, zlib, SQLite, libffi, xz and others | Desktop |
| Chaquopy | MIT | Android |
| UnityPy, tpk_ar, texture2ddecoder, etcpak, astc-encoder-py, brotli | MIT | All |
| Pillow | MIT-CMU (its wheel also carries the licenses of the libraries it vendors) | All |
| lz4 | BSD-3-Clause | All |
| rg-converters | GPL-3.0 | All |
| archspec | Apache-2.0 OR MIT | All |
| attrs | MIT | All |
| fsspec | BSD-3-Clause | All |
| imageio-ffmpeg | BSD-2-Clause | Desktop |
| FFmpeg, x264, x265 (Termux build, `--enable-gpl --enable-version3`) | GPL-3.0-or-later | Android |
| FFmpeg (static build inside imageio-ffmpeg, `--enable-gpl --enable-version3`) | GPL-3.0-or-later | Desktop |
| cricodecs 1.2.0 | **No license published** (no file, no metadata, none in its repository) | All |

`fmod_toolkit` (a UnityPy dependency, proprietary FMOD runtime) is deliberately not bundled;
`core/shims/fmod_toolkit.py` replaces it.

rg-converters (GPL-3.0) and the FFmpeg builds (GPL-3.0-or-later) are compatible with Hyoshi's
AGPL-3.0. The Android wheels are built from the PyPI source distributions by
`.github/workflows/android-wheels.yml`, which is the corresponding build recipe.

*This is a summary, not legal advice.*

## SekaiPy

The extra chart inputs and the converter are adapted from
[SekaiPy](https://github.com/mochiijun-zip/SekaiPy) by mochiijun-zip (AGPL-3.0).
