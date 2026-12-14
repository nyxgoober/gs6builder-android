# Hyoshi architecture

Hyoshi is a cross-platform fork of the GridlessSekai6 desktop chart builder.
The upstream Python stays unmodified; everything new is a layer around it.

## Shape

```
Flutter UI (Dart)
   │  BridgeClient  (JSON lines: {"id","method","params"} → {"id","result"|"error"|"progress"})
   ├─ desktop ── StdioBridgeClient ── `python -m hyoshi` child process
   └─ Android ── ChannelHost ──────── Kotlin HyoshiHost ── Chaquopy (in-process)
                                          │
                       hyoshi.bridge.Bridge → hyoshi.service.Service → gs6_api.py → upstream modules
                                                                        └────────→ ffmpeg (child process)
```

The bridge is transport-agnostic: the same `Bridge` serves a pipe on desktop, a Kotlin
callback on Android and a plain function call in tests. No UI code imports Python.

## Principles

1. **Upstream is read-only.** `sync.sh` pulls `charts.py`, `encode.py`,
   `untitledcharts.py`, `ccarchive.py`, `deps.py` and the base bundles unmodified into
   `core/upstream/`. Changes needed for a new platform belong in `gs6_api.py`,
   `hyoshi/service.py` or the host; extra chart formats are layered on at import time by
   `hyoshi/upstream_fixes.py`.
2. **One headless API.** `hyoshi.service.Service` is the only entry point for UI actions; it
   owns the working directories and decides things a UI should not (for example that
   compiles always include the iOS bundles). `Bridge` adds progress events and structured
   errors, nothing else, and refuses private methods.
3. **The host owns the file system.** Python writes results to a scratch folder; the Dart
   `OutputSink` moves them where the user asked (a directory on desktop; Downloads or a
   picked storage-framework folder on Android).
4. **Settings are portable.** The Flutter app keeps the preference keys of the old Compose app
   so settings survive the migration.

## Where things live

| Path | What |
|---|---|
| `core/hyoshi/` | `bridge` (protocol), `service` (the methods), `server` (stdio loop), `android` (Chaquopy entry), `ffmpeg` (discovery + runner seam), `upstream_fixes` (extra chart formats) |
| `core/gs6_api.py` | Headless port of the upstream `main.py` |
| `core/shims/fmod_toolkit.py` | Stand-in for UnityPy's unneeded `fmod_toolkit` dependency (all platforms) |
| `core/requirements/` | `desktop.txt` (full wheel closure) and `android.txt` (what Chaquopy installs) |
| `core/upstream/` | Synced, git-ignored: upstream modules + `bases/` |
| `flutter/lib/bridge/` | `BridgeClient`, `StdioBridgeClient`, `ChannelHost`, `PythonRuntime`, `OutputSink` |
| `flutter/android_overlay/` | Chaquopy/Kotlin/ffmpeg glue applied to the generated Android project |
| `flutter/tool/bundle_desktop_python.py` | Puts Python + wheels + core next to a desktop build |
| `flutter/tool/apply_desktop_name.py` | Window title and Windows file properties say "Hyoshi" (the generated project name is lowercase; the executable stays `hyoshi`) |
| `flutter/tool/collect_python_licenses.py` | Regenerates the Python entries of the Licenses page |

## Packaging

**Android.** `flutter create` generates the project; `android_overlay/apply.py` adds the
Chaquopy plugin (CPython 3.13, arm64-v8a, minSdk 29), flattens `core/` into the module's
python folder, extracts the base bundles from assets at first launch, and ships the Termux
ffmpeg build as `jniLibs` (it is run as a process, so the libraries must be extractable).
Native Python packages come from wheels that `android-wheels.yml` builds from PyPI sdists
with cibuildwheel; Pillow comes from Chaquopy's own repository. UnityPy's wheel has its
`fmod_toolkit` requirement removed (`patch_unitypy.py`). `tpk_ar` is pure Python but only
published as an sdist, and Chaquopy's pip cannot build one: without a wheel for it, pip
backtracks from `UnityPy 1.25` to 1.7.43, which imports `tkinter` on Android. The wheels job
builds the pinned UnityPy release, the `pure` job stages a `tpk_ar` wheel, and
`requirements/android.txt` pins `UnityPy==1.25.4` so a missing wheel fails the build instead
of silently downgrading.

**Windows and Linux.** Nothing is compiled. `bundle_desktop_python.py` unpacks a relocatable
CPython from python-build-standalone (checksum-verified) into `python/`, installs the wheels
in `core/requirements/desktop.txt` with `--only-binary=:all: --no-deps` into
`python-packages/`, and copies `core/` (with `upstream/` and the bases). ffmpeg is the binary
inside the `imageio-ffmpeg` wheel. The script then starts the bundled interpreter the way the
app does and fails if it cannot answer `init`. From source (`flutter run`), `PythonRuntime`
uses `HYOSHI_PYTHON` or `python3` on `PATH` and finds `core/` by walking up.

Environment overrides read by the desktop core: `HYOSHI_PYTHON`, `HYOSHI_CORE` (Dart);
`HYOSHI_FFMPEG`, `HYOSHI_BASES`, `HYOSHI_DATA_DIR` (Python).

## Stages

| Stage | Work | Status |
|---|---|---|
| 1 | Python core: bridge + runner seam | Done |
| 2 | `gs6_api.py` + upstream modules in `core/`, `sync.sh` updated | Done |
| 3 | Flutter mobile shell: glass nav, Files/Metadata/Convert/Import/Settings pages | Done |
| 4 | Wire bridge: desktop stdio, Android Chaquopy | Done (Android untested on a device) |
| 5 | Progress sheet, validation UI, import, about page | Todo |
| 6 | CI/packaging for desktop + Android; iOS gated on wheels + PyAV runner | Desktop and Android done; release/signing workflow todo |

## CI

- `analyze-flutter.yml`: `flutter analyze` and `flutter test` on every push.
- `test-core.yml`: the Python tests (including a real chart compile) on Linux and Windows.
- `android-wheels.yml`: Android wheels, reusable.
- `build.yml`: on pushes to `v4` (and manually) builds Android (debug-signed),
  Windows and Linux dev artifacts, each carrying Python. No signing secrets, no release.
- `release.yml`: manual; the same builds, plus release versioning, signing, attestation and
  an optional GitHub Release.
- `.github/actions/android-prepare` and `desktop-prepare` (toolchains + generated project)
  and `flutter-build` (the build command and its retry loop) are used by both workflows, so
  the dev and release builds only differ in versioning, signing, attestation and packaging.

## Known constraints

- iOS has no `fork`/`exec`: `_ff()` must become a `FfmpegRunner` implementation using
  in-process libav bindings, and the niche wheels need mobile recipes. `FfmpegRunner` is
  initialised by `Service.init` but `gs6_api` and upstream still call `subprocess` directly.
- `UnityPy` is pinned to 1.25.4 (both requirement files) because 1.25 needs `tpk_ar`; letting
  pip resolve it freely can downgrade to 1.7.43, which imports `tkinter`. CI runs
  `core/tools/patch_upstream.py` after `sync.sh` for the `ObjectReader` changes in 1.25.x.
- The Android Gradle patching targets the Kotlin-DSL project that `flutter create` emits
  today; `apply.py` stops with a message if the template changes shape.
