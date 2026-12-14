# Hyoshi
> [!IMPORTANT]
> This project is not maintained by YumYummity or prodeode. Suggestions, bugs or issues should be submitted to THIS repository instead of GridlessSekai6.

> [!NOTE]
> Something is brewing up in this branch! Keep your eyes peeled and get ready for a brand new cross-platform experience.

A fork of the upstream desktop app for packaging custom charts for [GridlessSekai6](https://github.com/UnknownSekai/GridlessSekai6). You fill in the metadata and assets, then the app produces either a project `.zip` or a compiled
`.chart.gs6` file the game loads.

(`mods/CUSTOM_CHARTS/builder` in GridlessSekai6).

License: AGPL-3.0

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
