#!/bin/bash
# Builds the iOS app and runs it in the iOS Simulator.
# Usage: scripts/run-ios.sh [simulator name]   (defaults to the first available iPhone)
# To give the simulator some music, copy a folder into the app's Documents folder once it's installed
# (scripts/make-demo-library.swift makes one), then reopen the app:
#   cp -R <folder> "$(xcrun simctl get_app_container booted app.disque.Disque data)/Documents/"
set -euo pipefail
cd "$(dirname "$0")/.."

DEVICE="${1:-$(xcrun simctl list devices available | grep -m1 -oE 'iPhone[^(]*' | sed 's/ *$//')}"
if [[ -z "$DEVICE" ]]; then
  echo "No iPhone simulator found. Install one with: xcodebuild -downloadPlatform iOS" >&2
  exit 1
fi
echo "Using simulator: $DEVICE"

DERIVED=build/ios
xcodebuild -project iOS/Disque.xcodeproj -scheme Disque -configuration Debug \
  -destination "platform=iOS Simulator,name=$DEVICE" -derivedDataPath "$DERIVED" -quiet build

xcrun simctl boot "$DEVICE" 2>/dev/null || true
# Show the Simulator app where there is one (newer Xcodes show simulators inside Xcode).
open -a Simulator 2>/dev/null || true
xcrun simctl install "$DEVICE" "$DERIVED/Build/Products/Debug-iphonesimulator/Disque.app"
xcrun simctl launch "$DEVICE" app.disque.Disque
