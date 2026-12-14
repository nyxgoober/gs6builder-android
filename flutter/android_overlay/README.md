# Android overlay

Everything the generated Flutter Android project needs to run the Python core, kept out of
the generated `flutter/android/` (CI creates that with `flutter create`).

| Path | What |
|---|---|
| `apply.py` | Run after `flutter create`. Patches Gradle for Chaquopy, adds the manifest bits, copies everything below in |
| `kotlin/` | `MainActivity` + `HyoshiHost`: Chaquopy start-up, the channel to Dart, ffmpeg linking, saving to Downloads/a picked folder |
| `jniLibs/arm64-v8a/` | The prebuilt ffmpeg executable and its libraries (Termux builds, GPL-3.0-or-later) |
| `res/` | Launcher icons (copied by `../tool/apply_android_icon.sh`) |
| `patch_unitypy.py` | Drops UnityPy's `fmod_toolkit` requirement from the Android wheel; `core/shims/fmod_toolkit.py` stands in |

Local build:

```sh
./sync.sh
cd flutter
flutter create --platforms=android --org us.crafties --project-name hyoshi .
sh tool/apply_android_icon.sh
python android_overlay/apply.py --wheels <folder with the cp313 android wheels>
flutter build apk --release --target-platform android-arm64
```

The wheels come from the `android-wheels` workflow (download its `wheels-*` artifacts).
