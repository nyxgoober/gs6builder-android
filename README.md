# Hyoshi
> [!IMPORTANT]
> This project is not maintained by YumYummity or prodeode. Suggestions, bugs or issues should be submitted to THIS repository instead of GridlessSekai6.

A fork of the upstream desktop app for packaging custom charts for [GridlessSekai6](https://github.com/UnknownSekai/GridlessSekai6). You fill in the metadata and assets, then the app produces either a project `.zip` or a compiled
`.chart.gs6` file the game loads.

(`mods/CUSTOM_CHARTS/builder` in GridlessSekai6).

License: AGPL-3.0

## Where did gs6builder-android go?

It didn't go anywhere! Hyoshi is the successor for gs6builder-android.

Hyoshi is gs6builder-android but cross-platform, written in Flutter. iOS support is on the roadmap and will be implemented but the time is not confirmed.

## Building

The app is Flutter (`flutter/`) over a Python core (`core/`).

```sh
./sync.sh                                                       # upstream modules + bases
python -m pip install --only-binary=:all: --no-deps -r core/requirements/desktop.txt
cd flutter && flutter create --platforms=linux --org us.crafties --project-name hyoshi .
flutter run -d linux                                            # uses python3 from PATH
```

CI builds Android (Chaquopy), Windows and Linux (a bundled Python with prebuilt wheels); see
`docs/ARCHITECTURE.md` for the layout and `flutter/android_overlay/README.md` for building the
Android app locally.
