#!/bin/bash
# Local build, no package manager, network access or developer account needed.
set -euo pipefail
cd "$(dirname "$0")"
case "${1:-}" in
  --universal) targets=(arm64 x86_64) ;;
  "") targets=("$(uname -m)") ;;
  *) echo "Usage: bash build.sh [--universal]" >&2; exit 1 ;;
esac
mkdir -p dist .build/modules
stage="$(mktemp -d "$PWD/.build/product.XXXXXX")"
app="$stage/AJ Radio Cat.app"
resources="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$resources"
cp Resources/Info.plist "$app/Contents/"
cp Resources/Radio.icns Resources/Agent.txt Resources/Daily.txt Resources/Styles.txt LICENSE "$resources/"
for dir in Kittens TagFonts; do
  /usr/bin/ditto --norsrc --noextattr "Resources/$dir" "$resources/$dir"
done
/usr/bin/plutil -lint "$app/Contents/Info.plist"
binaries=()
for arch in "${targets[@]}"; do
  echo "Building for ${arch}…"
  xcrun swiftc -O -swift-version 5 -target "${arch}-apple-macosx14.0" \
    -module-cache-path "$PWD/.build/modules" Sources/*.swift -o "$stage/$arch"
  binaries+=("$stage/$arch")
done
xcrun lipo -create "${binaries[@]}" -output "$app/Contents/MacOS/AJRadioCat"
/usr/bin/codesign --force --sign - --timestamp=none "$app"
/usr/bin/codesign --verify --deep --strict "$app"
if [[ -e "dist/AJ Radio Cat.app" ]]; then
  mv "dist/AJ Radio Cat.app" "$stage/previous.app"
fi
mv "$app" dist/
echo "Ready: $PWD/dist/AJ Radio Cat.app"
