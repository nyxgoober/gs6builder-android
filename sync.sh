#!/usr/bin/env bash
# Pulls the upstream builder modules and base bundles, unmodified, into core/upstream/.
# Run it once before running the core from source, and in CI before any build.
set -euo pipefail
cd "$(dirname "$0")"

[ -d upstream ] || git clone --depth 1 https://github.com/UnknownSekai/GridlessSekai6.git upstream

SRC=upstream/mods/CUSTOM_CHARTS/builder
DST=core/upstream

mkdir -p "$DST"
for f in charts encode deps untitledcharts ccarchive; do
    cp "$SRC/$f.py" "$DST/"
done

# deps.py resolves its bases folder next to itself, so this is also the default location.
rm -rf "$DST/bases"
cp -r "$SRC/bases" "$DST/bases"

echo "Upstream commit: $(git -C upstream rev-parse --short HEAD)"
