# Hyoshi architecture

Hyoshi is a cross-platform fork of the GridlessSekai6 desktop chart builder.
The upstream Python stays unmodified; everything new is a layer around it.

## Shape

```
Flutter UI (Dart) ──┐
Android app (now)  ─┼─→ JSON bridge ─→ gs6_api.py ─→ upstream modules
CLI / tests        ─┘                       └────────→ FfmpegRunner
                                                       ├─ SubprocessRunner (desktop, Android)
                                                       └─ PyAVRunner (iOS, backlog)
```

The bridge is deliberately transport-agnostic: desktop can use stdio, Android
can use an in-process FFI channel via `serious_python`, and tests can call
`Bridge.handle()` directly. No UI code imports Python.

## Principles

1. **Upstream is read-only.** `sync.sh` keeps pulling `charts.py`, `encode.py`,
   `untitledcharts.py`, `ccarchive.py` and `deps.py` unmodified. Changes that
   are needed for a new platform belong in `gs6_api.py` or a runner.
2. **One headless API.** `gs6_api.py` is the only entry point for UI actions.
   `Bridge` adds progress events and structured errors, nothing else.
3. **FFmpeg behind one seam.** `FfmpegRunner` isolates the one thing iOS cannot
   do (spawn child processes). Swapping in a PyAV implementation is additive.
4. **Settings are portable.** Mirror the current `AppSettings.kt` keys in the
   Flutter app's preferences so projects and settings survive migration.

## Stages

| Stage | Work | Status |
|---|---|---|
| 1 | Python core: bridge + runner seam | Started (`core/`) |
| 2 | Extract `gs6_api.py` + upstream modules into `core/`, update `sync.sh` | Todo |
| 3 | Flutter mobile shell: glass nav, Files/Metadata/Import/Settings pages | Started (`flutter/lib/`) |
| 4 | Wire bridge: memory client now, desktop stdio and Android via `serious_python` later | Interface in `flutter/lib/bridge/` |
| 5 | Progress sheet, validation UI, import, about page | Todo |
| 6 | CI/packaging for desktop + Android; iOS gated on wheels + PyAV runner | Todo |

## CI

- `analyze-flutter.yml` runs `flutter analyze` on every push.
- `build-flutter-apk.yml` builds the Flutter app in release mode for arm64 on
  pushes to `v4` (and manually), generating the Android platform files in CI.
  It uploads a dev APK artifact without signing secrets or a GitHub Release.

## Known constraints

- The Android wheel CI already builds `cp313` arm64 wheels; check whether the
  embedded CPython used by `serious_python` can reuse them before building a
  second wheel pipeline.
- iOS has no `fork`/`exec`: `_ff()` must become a `FfmpegRunner` implementation
  using in-process libav bindings, and the niche wheels need mobile recipes.
- `UnityPy` stays pinned to 1.24.2 (`ObjectReader.stripped` was renamed in
  1.25.x).
