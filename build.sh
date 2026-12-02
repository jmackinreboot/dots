#!/bin/zsh
# Tests the rules, then builds Dots.app next to this script.
set -euo pipefail
cd "${0:A:h}"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
# Build outside Documents so synced-folder metadata can't break code signing.
work="$HOME/Library/Caches/DotsGameBuild"

swift test --scratch-path "$work"
swift build -c release --product Dots --scratch-path "$work"

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
app="$stage/Dots.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$stage/AppIcon.iconset"
cp "$(swift build -c release --scratch-path "$work" --show-bin-path)/Dots" "$app/Contents/MacOS/"
cp Support/Info.plist "$app/Contents/"
swift Support/make_icon.swift "$stage/icon.png"
for s in 16 32 128 256 512; do
  sips -z $s $s "$stage/icon.png" --out "$stage/AppIcon.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) "$stage/icon.png" --out "$stage/AppIcon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$stage/AppIcon.iconset" -o "$app/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$app"
rm -rf Dots.app
ditto "$app" Dots.app
echo "Built $PWD/Dots.app"
