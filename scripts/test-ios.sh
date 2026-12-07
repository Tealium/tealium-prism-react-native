#!/bin/bash
# Runs the iOS unit tests of the packages whose schemes are listed in the loop below, through the
# example workspace. Requires `pod install` in example/ios first, which generates the test schemes.
# When a package gains a "Tests" test_spec, add it to the `:testspecs` entries in
# example/ios/Podfile and add its `<Pod>-Unit-Tests` scheme to the loop.
# Run via: yarn test:ios [destination]
# The default destination omits the OS so it works with any local runtime; CI passes a pinned one.
set -euo pipefail

cd "$(dirname "$0")/.."

DESTINATION="${1:-platform=iOS Simulator,name=iPhone 17 Pro}"

for SCHEME in TealiumPrismReactNative-Unit-Tests TealiumPrismReactNativeContextApi-Unit-Tests; do
  xcodebuild test \
    -workspace example/ios/TealiumPrismReactNativeExample.xcworkspace \
    -scheme "$SCHEME" \
    -destination "$DESTINATION"
done
