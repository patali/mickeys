#!/bin/bash
# Checks, tests and builds "Mic Keys.app" on a Mac.
#
#   ./build.sh               check, test, build
#   ./build.sh --skip-tests  check and build only
#
# The app is signed for this Mac only, unless CODESIGN_IDENTITY names a certificate. macOS ties
# the permissions it gives an app to its signature, so with the default signature it asks for
# them again after every build that changed something.
set -euo pipefail
cd "$(dirname "$0")"

if ! command -v blood >/dev/null; then
    echo 'The Blood toolchain is not on PATH. Install it from https://github.com/anomalyco/blood' >&2
    exit 1
fi
if ! xcrun --show-sdk-path >/dev/null 2>&1; then
    echo 'The macOS SDK is missing. Install it with: xcode-select --install' >&2
    exit 1
fi

blood check
if [[ "${1:-}" != --skip-tests ]]; then blood test; fi

app="$PWD/Mic Keys.app"
if pgrep -f "$app/Contents/MacOS/MicKeys" >/dev/null; then
    echo 'Mic Keys is running from this folder. Quit it from its menu bar icon, then build again.' >&2
    exit 1
fi

# Built and signed in a folder of its own, because synced folders attach attributes to files that
# a signature does not allow.
stage=$(mktemp -d "${TMPDIR:-/tmp}/mickeys.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
out="$stage/Mic Keys.app"
mkdir -p "$out/Contents/MacOS" "$out/Contents/Resources"
cp assets/Info.plist "$out/Contents/Info.plist"
cp assets/app.icns "$out/Contents/Resources/app.icns"
blood build mickeys.main -o "$out/Contents/MacOS/MicKeys"
xattr -cr "$out"
codesign --force --sign "${CODESIGN_IDENTITY:--}" "$out"
codesign --verify --strict "$out"

rm -rf "$app"
ditto "$out" "$app"
echo "Built $app"
