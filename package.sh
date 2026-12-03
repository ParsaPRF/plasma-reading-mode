#!/usr/bin/env bash
# Build dist/org.parsa.readingmode.plasmoid — the file users download.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$here"

version=$(grep -oE '"Version": *"[^"]+"' metadata.json | head -1 | cut -d'"' -f4)
out="dist/org.parsa.readingmode.plasmoid"

mkdir -p dist
rm -f "$out"

# The plasmoid archive is a zip whose root holds metadata.json and contents/.
zip -rq "$out" metadata.json contents -x '*.git*' -x '*/.*'

echo "Built $out (version $version, $(du -h "$out" | cut -f1))"
