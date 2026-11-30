#!/bin/bash
# Builds the iOS deep link plugin: ios/plugins/deeplink/DeepLink.xcframework
# (device arm64 + simulator arm64). Run from anywhere; needs Xcode.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
OUT="$ROOT/ios/plugins/deeplink"
TMP="$(mktemp -d)"
FLAGS=(-x objective-c++ -std=c++17 -fobjc-arc -fmodules -O2 -Wall -Werror)
xcrun -sdk iphoneos clang++ "${FLAGS[@]}" -target arm64-apple-ios15.0 -c "$HERE/DeepLink.mm" -o "$TMP/dev.o"
xcrun -sdk iphonesimulator clang++ "${FLAGS[@]}" -target arm64-apple-ios15.0-simulator -c "$HERE/DeepLink.mm" -o "$TMP/sim.o"
mkdir -p "$TMP/dev" "$TMP/sim"
xcrun libtool -static -o "$TMP/dev/libdeeplink.a" "$TMP/dev.o"
xcrun libtool -static -o "$TMP/sim/libdeeplink.a" "$TMP/sim.o"
rm -rf "$OUT/DeepLink.xcframework"
xcodebuild -create-xcframework -library "$TMP/dev/libdeeplink.a" -library "$TMP/sim/libdeeplink.a" \
  -output "$OUT/DeepLink.xcframework" >/dev/null
rm -rf "$TMP"
echo "built $OUT/DeepLink.xcframework"
