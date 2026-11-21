#!/bin/bash
# Builds dist/Altitude.app from the Swift package, and dist/Altitude.dmg to give to others.
# ./build.sh --install also replaces /Applications/Altitude.app with this build and restarts it.
set -euo pipefail
cd "$(dirname "$0")"

BUNDLE_ID="app.altitudekeys.Altitude"

swift build -c release
BIN="$(swift build -c release --show-bin-path)/WinKeysForExcel"
APP="dist/Altitude.app"

rm -rf "$APP" dist/WinKeysForExcel.app
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Altitude"
cp Support/Info.plist "$APP/Contents/Info.plist"
cp Support/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp Resources/sequences.json "$APP/Contents/Resources/sequences.json"
# The app switches a sequence on only if this file holds a passing self-test for it.
cp Resources/selftest-results.json "$APP/Contents/Resources/selftest-results.json"
# Word and PowerPoint: their own sequences and results, when the project has them.
for f in Resources/sequences-*.json Resources/selftest-results-*.json; do
    [ -e "$f" ] && cp "$f" "$APP/Contents/Resources/"
done

# A real signing identity keeps the app "the same app" across rebuilds, so macOS keeps its
# keyboard permission. Used only when this Mac has exactly one; otherwise ad-hoc ("-").
IDENTITIES="$(security find-identity -v -p codesigning | awk '/^ *[0-9]+\) /{print $2}')"
if [ "$(printf '%s\n' "$IDENTITIES" | grep -c .)" = "1" ]; then
    SIGN_AS="$IDENTITIES"
else
    SIGN_AS="-"
fi
if ! codesign --force --timestamp=none --sign "$SIGN_AS" --identifier "$BUNDLE_ID" "$APP"; then
    echo "Signing with $SIGN_AS failed; signing ad-hoc instead"
    codesign --force --sign - --identifier "$BUNDLE_ID" "$APP"
fi
codesign -dvv "$APP" 2>&1 | grep -E '^(Identifier|Authority|TeamIdentifier|Signature)=' || true
echo "Built $(pwd)/$APP"

# The disk image: the app, a shortcut to Applications to drag it onto, and the install notes.
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
cp Support/How-to-Install.txt "$STAGE/How to Install.txt"
rm -f dist/Altitude.dmg
hdiutil create -quiet -volname "Altitude" -srcfolder "$STAGE" -fs HFS+ -format UDZO dist/Altitude.dmg
echo "Built $(pwd)/dist/Altitude.dmg"

# --install: swap the copy in Applications for this build and start it again.
if [ "${1:-}" = "--install" ]; then
    osascript -e 'tell application id "'"$BUNDLE_ID"'" to quit' >/dev/null 2>&1 || true
    pkill -x Altitude 2>/dev/null || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -x Altitude >/dev/null || break; sleep 0.5; done
    rm -rf /Applications/Altitude.app
    ditto "$APP" /Applications/Altitude.app
    open /Applications/Altitude.app
    echo "Installed and started /Applications/Altitude.app"
fi
