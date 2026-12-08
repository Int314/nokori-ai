#!/bin/bash
# Runs every test. It regenerates the Xcode project first, because a file added since the last
# xcodegen generate is left out of the build, and its tests would silently not run.
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/check-rules.sh
xcodegen generate --quiet
(cd Packages/UsageCore && swift test --quiet)
xcodebuild -project NokoriAI.xcodeproj -scheme NokoriMac -destination "platform=macOS,arch=$(uname -m)" -derivedDataPath DerivedData \
  -skipPackagePluginValidation -skipMacroValidation -quiet test
