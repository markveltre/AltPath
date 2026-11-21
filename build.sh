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
# The app switches a sequence on only if this file holds a passing self-test for it.
cp Resources/selftest-results.json "$APP/Contents/Resources/selftest-results.json"

# A real signing identity keeps the app "the same app" across rebuilds, so macOS keeps its
# keyboard permission. Used only when this Mac has exactly one; otherwise ad-hoc ("-").
IDENTITIES="$(security find-identity -v -p codesigning | awk '/^ *[0-9]+\) /{print $2}')"
if [ "$(printf '%s\n' "$IDENTITIES" | grep -c .)" = "1" ]; then
    SIGN_AS="$IDENTITIES"
else
    SIGN_AS="-"
fi
if ! codesign --force --timestamp=none --sign "$SIGN_AS" --identifier local.WinKeysForExcel "$APP"; then
    echo "Signing with $SIGN_AS failed; signing ad-hoc instead"
    codesign --force --sign - --identifier local.WinKeysForExcel "$APP"
fi
codesign -dvv "$APP" 2>&1 | grep -E '^(Identifier|Authority|TeamIdentifier|Signature)=' || true

echo "Built $(pwd)/$APP"
