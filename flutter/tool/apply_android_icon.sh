#!/usr/bin/env sh
# Puts the launcher icon into the generated Flutter Android
# project. Run from anywhere, after `flutter create --platforms=android .`.
set -eu
flutter_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
src="$flutter_dir/android_overlay/res"
dst="$flutter_dir/android/app/src/main/res"
[ -d "$dst" ] || { echo "No Android project yet: run flutter create first" >&2; exit 1; }
for dir in "$src"/mipmap-*; do
  mkdir -p "$dst/$(basename "$dir")"
  cp "$dir"/* "$dst/$(basename "$dir")/"
done
mkdir -p "$dst/values"
cp "$src/values/ic_launcher_background.xml" "$dst/values/"
