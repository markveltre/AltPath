#!/bin/bash
# Builds dist/WinKeysForExcel.app from the Swift package.
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release
BIN="$(swift build -c release --show-bin-path)/WinKeysForExcel"
APP="dist/WinKeysForExcel.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/WinKeysForExcel"
cp Support/Info.plist "$APP/Contents/Info.plist"
cp Resources/sequences.json "$APP/Contents/Resources/sequences.json"
codesign --force --sign - --identifier local.WinKeysForExcel "$APP"

echo "Built $(pwd)/$APP"
