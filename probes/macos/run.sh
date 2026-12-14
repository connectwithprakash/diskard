#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
src="$PWD/probes/macos"
build="$PWD/target/scope-probe"
app="$build/ScopeProbe.app"
mkdir -p "$app/Contents/MacOS"
cp "$src/Info.plist" "$app/Contents/"
cargo build --locked --target-dir "$PWD/target" -p diskard-scope-probe
swiftc -import-objc-header "$src/bridge.h" "$PWD/target/debug/libdiskard_scope_probe.a" -module-cache-path "$build/modules" "$src/main.swift" -o "$app/Contents/MacOS/ScopeProbe"
codesign --force --sign - --entitlements "$src/sandbox.plist" "$app"
codesign --verify --strict "$app"
if [[ "${1:-}" != "--build-only" ]]; then
  python3 "$src/fixture.py" "$app"
fi
