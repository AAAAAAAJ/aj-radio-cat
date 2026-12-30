#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "${1:-}" != "--skip-build" ]]; then
  bash build.sh --universal
fi
bin="dist/AJ Radio Cat.app/Contents/MacOS/AJRadioCat"
for arch in arm64 x86_64; do
  xcrun lipo "$bin" -verify_arch "$arch"
done
codesign --verify --strict --deep "dist/AJ Radio Cat.app"
"$bin" --self-test
cd dist
archive="AJ-Radio-Cat-macOS.zip"
ditto -c -k --norsrc --noextattr --keepParent "AJ Radio Cat.app" "$archive"
shasum -a 256 "$archive" > SHA256SUMS
shasum -a 256 -c SHA256SUMS
