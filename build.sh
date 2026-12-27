#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build/Garden.iconset
bundle='Mochi Garden.app'
app="$bundle/Contents"
mkdir -p "$app/Resources" "$app/MacOS"
cp Info.plist "$app"
plutil -lint "$app/Info.plist"
for n in 16 32 128 256 512; do
  sips -z "$n" "$n" Icon.png --out ".build/Garden.iconset/icon_${n}x${n}.png" >/dev/null
  sips -z "$((n*2))" "$((n*2))" Icon.png --out ".build/Garden.iconset/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns .build/Garden.iconset -o "$app/Resources/Garden.icns"
for platform in arm64 x86_64; do
  swiftc -swift-version 5 -O -whole-module-optimization -target "${platform}-apple-macosx13.0" Sources/*.swift -o ".build/Garden-$platform"
done
lipo -create .build/Garden-arm64 .build/Garden-x86_64 -output "$app/MacOS/MochiGarden"
codesign --force --options runtime --sign - --identifier local.mochi.garden "$bundle"
codesign --verify --strict --all-architectures --verbose=2 "$bundle"
