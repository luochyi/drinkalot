#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
out="$root/build/macos"
app="$out/喝了吗.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$out/dmg"
cp "$root/macos/Info.plist" "$app/Contents/Info.plist"
cp "$root/macos/Resources/"* "$app/Contents/Resources/"
swiftc -target arm64-apple-macos13.0 -O "$root/macos/WaterState.swift" "$root/macos/App.swift" -o "$app/Contents/MacOS/WaterBuddy" -framework SwiftUI -framework AppKit
codesign --force --deep --sign - "$app"
cp -R "$app" "$out/dmg/"
ln -sfn /Applications "$out/dmg/Applications"
printf '请将“喝了吗”拖入 Applications 文件夹。\n' > "$out/dmg/安装说明.txt"
hdiutil create -volname '喝了吗' -srcfolder "$out/dmg" -ov -format UDZO "$out/喝了吗.dmg"
