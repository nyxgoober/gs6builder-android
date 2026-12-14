# Third-party code and licenses

Hyoshi is distributed under the **GNU Affero General Public License v3**
(see `LICENSE` at the repository root). This file lists what else is in it.

## Code copied or derived into this repository

| Hyoshi file | Derived from | License | Changes |
|---|---|---|---|
| `lib/glass/glass_press.dart` | `lib/widgets/mornye_glass_press.dart` | LGPL-3.0-only | Renamed `HyoshiGlassPress`; `MornyeMotion.glassPressSpring` replaced by a local spring (300 ms, 0.25 bounce); reduce-motion check uses `MediaQuery.disableAnimationsOf` only. |
| `lib/glass/liquid_backdrop.dart` | `lib/widgets/mornye_liquid_backdrop.dart` | LGPL-3.0-only | Renamed `HyoshiLiquidBackdrop`; removed `GlassWindowSpace` and Mornye theme lookups, made quality a parameter; held-lens and pinch options restored for the slider and switch. |
| `lib/glass/glass_menu.dart` | `lib/widgets/mornye_context_menu.dart` | LGPL-3.0-only | Cut down to the pouring glass menu; local springs; own panel and rows. |
| `lib/glass/glass_dialog.dart` | `lib/widgets/app_alert_dialog.dart` | LGPL-3.0-only | Only the phone glass alert and its scale-only route; uses Hyoshi's buttons. |
| `lib/glass/glass_slider.dart` | `lib/widgets/mornye_slider.dart` | LGPL-3.0-only | Renamed `HyoshiGlassSlider`; no Riverpod or Mornye theme, local springs, horizontal only, lens drawn by `HyoshiLiquidBackdrop`. |
| `lib/glass/glass_switch.dart` | `lib/widgets/app_switch.dart` | LGPL-3.0-only | Renamed `HyoshiGlassSwitch`; only the phone glass switch, no Material expressive/desktop/icon variants, local springs, lens drawn by `HyoshiLiquidBackdrop`. |

Source: <https://github.com/mornyeapp/mornye>, Copyright 2026 zarzet.

The license texts are in `third_party/mornye/` (`LICENSE` is the LGPL-3.0,
`COPYING` the GPL-3.0 it is written on top of, `NOTICE` is Mornye's own
notice). They are bundled as assets and appear on the app's Licenses page.

Each derived file keeps an `SPDX-License-Identifier: LGPL-3.0-only` header, the
copyright line of the original and a note of what was changed. **Those files
stay under the LGPL-3.0**; if you modify them, say so in the header and keep
the notice. The rest of Hyoshi is AGPL-3.0, and the combined app is distributed
under the AGPL-3.0. The LGPL-3.0 is the GPL-3.0 plus extra permissions, and the
GPL-3.0 and AGPL-3.0 allow being combined (GPL-3.0 section 13, AGPL-3.0
section 13), so the two sit together in one app.

Keep the AGPL license text at the repository root next to this file.

## Packages

| Package | License | Use |
|---|---|---|
| `liquid_glass_widgets` | MIT | Shader glass, glass scaffold and tab bar. Not copied; used as a dependency. |
| other pub dependencies | see Licenses page | Flutter lists them automatically. |

Mornye's own glass is built on the same `liquid_glass_widgets` package, so
nothing from Mornye's LGPL layer is needed to use it.


## Python backend

The Python core (`core/`) and what it bundles. The full license texts are on the app's
Licenses page (Backend); they are generated from the wheels themselves by
`tool/collect_python_licenses.py` and stored in `third_party/python/licenses.json`.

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
