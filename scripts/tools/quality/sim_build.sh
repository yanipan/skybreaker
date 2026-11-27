#!/bin/zsh
# Skybreaker: build an arm64 iOS Simulator app from the current working tree (Godot 4.6.3 DEBUG template).
# Nothing tracked in the repo is touched: the project is copied to builds/sim_r1/proj and exported there.
# export_presets.cfg is read as is (iOS Release preset already has export_project_only=true).
# Redo the whole script after every change: the export rewrites the xcframework (wipes the retag) and the pck.
set -e
HERE=${0:A:h}; REPO=${HERE:h:h:h}; S=$REPO/builds/sim_r1
G=/Applications/Godot.app/Contents/MacOS/Godot
mkdir -p $S/proj $S/ios $S/tools
# 1. Copy the project out (no .git, builds, docs, store shots, android tree).
rsync -a --delete --exclude .git --exclude builds --exclude docs --exclude assets/store --exclude android $REPO/ $S/proj/
# 2. Import + export the Xcode project with the debug template (debug = offline: no telemetry, no leaderboard calls).
( cd $S/proj && $G --headless --path . --import > $S/import.log 2>&1 || true )
( cd $S/proj && $G --headless --path . --export-debug "iOS Release" $S/ios/skybreaker.ipa > $S/export.log 2>&1 )
# 3. Godot's simulator slice is x86_64 only; iOS 26 simulators refuse it. Retag the arm64 device lib as simulator.
python3 $HERE/sim_retag.py $S/ios/skybreaker.xcframework/ios-arm64/libgodot.a \
  $S/ios/skybreaker.xcframework/ios-arm64_x86_64-simulator/libgodot.a
# 4. MetalFX stub (the simulator SDK has no MetalFX.framework).
xcrun --sdk iphonesimulator clang -target arm64-apple-ios15.0-simulator -fobjc-arc -c $HERE/sim_metalfx_stub.m -o $S/tools/metalfx_stub.o
# 5. Build, ad-hoc signed, arm64 only.
cd $S/ios
xcodebuild -project skybreaker.xcodeproj -scheme skybreaker -configuration Debug -sdk iphonesimulator \
  -derivedDataPath $S/dd ARCHS=arm64 ONLY_ACTIVE_ARCH=NO \
  CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= CODE_SIGN_STYLE=Manual \
  "OTHER_LDFLAGS=\$(inherited) $S/tools/metalfx_stub.o" build > $S/xcodebuild.log 2>&1 || { tail -30 $S/xcodebuild.log; exit 1; }
echo "App: $S/dd/Build/Products/Debug-iphonesimulator/skybreaker.app"
