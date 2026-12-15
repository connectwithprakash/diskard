#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
src="$PWD/apps/macos"
out="$PWD/target/mac"
app="$out/Diskard.app"
export MACOSX_DEPLOYMENT_TARGET=14.0
cargo build --locked --target-dir "$PWD/target" -p diskard-mac
mkdir -p "$app/Contents/MacOS"
cp "$src/Info.plist" "$app/Contents/"
compile() {
 swiftc -parse-as-library -module-cache-path "$out/swift-cache" -import-objc-header "$src/bridge.h" "$src/Store.swift" "$src/Views.swift" "$PWD/target/debug/libdiskard_mac.a" "$@"
}
compile "$src/App.swift" -o "$app/Contents/MacOS/Diskard"
codesign --force --sign - --entitlements "$src/sandbox.plist" "$app"
codesign --verify --strict "$app"
if [[ "${1:-}" == --test ]]; then
 compile "$src/Tests.swift" -o "$out/Tests"
 "$out/Tests"
fi
if [[ "${1:-}" == --sandbox-test ]]; then
 check="$out/DiskardChecks.app"
 mkdir -p "$check/Contents/MacOS"
 sed 's/ScopeProbe/DiskardChecks/g;s/Editor/Viewer/g' probes/macos/Info.plist > "$check/Contents/Info.plist"
 compile "$src/Sandbox.swift" -o "$check/Contents/MacOS/DiskardChecks"
 codesign --force --sign - --entitlements "$src/sandbox.plist" "$check"
 python3 probes/macos/fixture.py "$check"
fi
