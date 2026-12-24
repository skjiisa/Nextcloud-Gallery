#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

# The app hosts the tests and restores saved sessions at launch. Give it a
# disposable device so a developer's signed-in simulator is never involved.
device=$(xcrun simctl create "Gallery Tests $$" com.apple.CoreSimulator.SimDeviceType.iPhone-17)
trap 'xcrun simctl delete "$device"' EXIT

xcodebuild test \
    -project "Nextcloud Gallery.xcodeproj" \
    -scheme "Nextcloud Gallery" \
    -destination "platform=iOS Simulator,id=$device" \
    -parallel-testing-enabled NO \
    -onlyUsePackageVersionsFromResolvedFile \
    "$@"
