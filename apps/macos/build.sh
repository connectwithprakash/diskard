#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
src="$PWD/apps/macos"
out="$PWD/target/mac"
app="$out/Diskard.app"
export MACOSX_DEPLOYMENT_TARGET=14.0
if [[ "${1:-}" == --preview ]]; then
 export CARGO_PROFILE_DEV_DEBUG=0
 export RUSTFLAGS="--remap-path-prefix=$HOME=/build"
fi
# Optimize the inventory and its monomorphized callback even in local previews.
cargo build --config 'profile.dev.package.diskard-core.opt-level=2' \
 --config 'profile.dev.package.diskard-mac.opt-level=2' --locked --target-dir "$PWD/target" -p diskard-mac
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$src/Diskard.icns" "$app/Contents/Resources/"
cp "$src/Info.plist" "$app/Contents/"
compile() {
 swiftc -target "$(uname -m)-apple-macosx$MACOSX_DEPLOYMENT_TARGET" -parse-as-library -module-cache-path "$out/swift-cache" -import-objc-header "$src/bridge.h" "$src/Tools.swift" "$src/DesignSystem.swift" "$src/Demo.swift" "$src/History.swift" "$src/Store.swift" "$src/Explorer.swift" "$src/Artifacts.swift" "$src/DeveloperGuide.swift" "$src/Planning.swift" "$src/Trash.swift" "$src/Views.swift" "$PWD/target/debug/libdiskard_mac.a" "$@"
}
if [[ "${1:-}" == --scene-test ]]; then
  swift -module-cache-path "$out/swift-cache" -e '
    import Cocoa
    if (CGSessionCopyCurrentDictionary() as? [String: Any])?["CGSSessionScreenIsLocked"] as? Bool == true {
      print("Scene check blocked: locked desktop. Use an unlocked test session.")
      exit(1)
    }'
  scene="$out/RCScene.app"
  mkdir -p "$scene/Contents/MacOS"
  sed 's/org.diskard.Mac/org.diskard.Test.RCScene/' "$src/Info.plist" >"$scene/Contents/Info.plist"
  compile -D DISKARD_SCENE_TEST "$src/App.swift" "$src/SceneChecks.swift" -o "$scene/Contents/MacOS/Diskard"
  codesign --force -s - --entitlements "$src/sandbox.plist" "$scene"
  log=$(mktemp "$out/scene.XXXXXXXX")
  result=0
  open -W -n --stdout "$log" --stderr "$log.err" "$scene" || result=$?
  cat "$log"
  if [[ "$result" != 0 ]] || ! grep -qx 'Review cancellation and keyboard reopen passed' "$log"; then
    echo "Scene fixture did not finish (open status $result)" >&2
    # Report renderer failures without dumping private paths from system logs.
    if grep -q 'MTLLoader.*Target device architecture is nil' "$log.err"; then
      echo "Metal loader could not determine the target device architecture" >&2
    fi
    exit 1
  fi
  exit
fi
compile "$src/App.swift" -o "$app/Contents/MacOS/Diskard"
if [[ "${1:-}" == --preview ]]; then strip -S -x "$app/Contents/MacOS/Diskard"; fi
codesign --force --sign - --entitlements "$src/sandbox.plist" "$app"
codesign --verify --strict "$app"
require_test_completion() {
  awk '{print} /^B04 B07 skipped scope, recovery, refresh and stale timestamp passed$/ {complete=1}
       END {if (!complete) {print "Native tests exited before completion" > "/dev/stderr"; exit 1}}'
}
if [[ "${1:-}" == --upgrade-check ]]; then
  compile "$src/UpgradeChecks.swift" -o "$out/UpgradeChecks"
  exit
fi
if [[ "${1:-}" == --offline-test ]]; then
  compile "$src/Tests.swift" -o "$out/OfflineTests"
  # Apply the restriction only to test processes. Leave host connectivity intact.
  policy='(version 1)(allow default)(deny network*)'
  sandbox-exec -p "$policy" /usr/bin/python3 - <<'PYTEST'
import socket
try:
    socket.socket().bind(("127.0.0.1", 0))
except PermissionError:
    print("RC01 loopback bind denied")
else:
    raise SystemExit("Network restriction missing")
PYTEST
  DISKARD_WINDOW_QA=1 sandbox-exec -p "$policy" "$out/OfflineTests" | require_test_completion
  exit
fi
if [[ "${1:-}" == --test || "${1:-}" == --preview ]]; then
 compile "$src/Tests.swift" -o "$out/Tests"
 "$out/Tests" | require_test_completion
fi
if [[ "${1:-}" == --trash-test ]]; then
 [[ "${RUNNER_ENVIRONMENT:-}" == github-hosted && "${RUNNER_OS:-}" == macOS ]] || exit 2
 check="$out/TrashChecks.app"
 mkdir -p "$check/Contents/MacOS"
 sed 's/ScopeProbe/TrashChecks/g' probes/macos/Info.plist > "$check/Contents/Info.plist"
 compile "$src/TrashChecks.swift" -o "$check/Contents/MacOS/TrashChecks"
 codesign --force --sign - --entitlements "$src/sandbox.plist" "$check"
 codesign --verify --strict "$check"
 python3 "$src/trash_fixture.py" "$check"
fi
if [[ "${1:-}" == --sandbox-test ]]; then
 check="$out/DiskardChecks.app"
 mkdir -p "$check/Contents/MacOS"
 sed 's/ScopeProbe/DiskardChecks/g;s/Editor/Viewer/g' probes/macos/Info.plist > "$check/Contents/Info.plist"
 compile "$src/Sandbox.swift" -o "$check/Contents/MacOS/DiskardChecks"
 codesign --force --sign - --entitlements "$src/sandbox.plist" "$check"
 python3 probes/macos/fixture.py "$check" --check-erasure
fi
if [[ "${1:-}" == --volume-probe ]]; then
 check="$out/VolumeProbe.app"
 mkdir -p "$check/Contents/MacOS"
 sed 's/org.diskard.Mac/org.diskard.VolumeProbe/;s/>Diskard</>VolumeProbe</g' "$src/Info.plist" > "$check/Contents/Info.plist"
 tmp=$(mktemp -d /private/tmp/diskard-volume.XXXXXX)
 mkdir -p "$out/volume-fixture"
 printf sample > "$out/volume-fixture/sample.txt"
 printf sample > "$tmp/sample.txt"
 plutil -insert Fixtures -json '[]' "$check/Contents/Info.plist"
 plutil -insert Fixtures.0 -string "$out/volume-fixture" "$check/Contents/Info.plist"
 plutil -insert Fixtures.1 -string "$tmp" "$check/Contents/Info.plist"
 compile "$src/VolumeProbe.swift" -o "$check/Contents/MacOS/VolumeProbe"
 codesign --force --sign - --entitlements "$src/sandbox.plist" "$check"
 echo "Temporary fixture: $tmp"
fi
if [[ "${1:-}" == --hosted-volume || "${1:-}" == --prepare-volume ]]; then
 [[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_ENVIRONMENT:-}" == github-hosted && "${RUNNER_OS:-}" == macOS ]] || exit 2
 check="$out/HostedVolume.app"
 mkdir -p "$check/Contents/MacOS"
 sed 's/ScopeProbe/HostedVolume/g;s/Editor/Viewer/g' probes/macos/Info.plist > "$check/Contents/Info.plist"
 compile "$src/HostedVolume.swift" -o "$check/Contents/MacOS/HostedVolume"
 codesign --force --sign - --entitlements "$src/sandbox.plist" "$check"
 codesign --verify --strict "$check"
 if [[ "$1" == --hosted-volume ]]; then python3 "$src/hosted_volume.py" "$check"; fi
fi
if [[ "${1:-}" == --preview ]]; then
 binary="$app/Contents/MacOS/Diskard"
 minimum=$(otool -l "$binary" | awk '$1 == "minos" {print $2}')
 [[ "$minimum" == "$(plutil -extract LSMinimumSystemVersion raw "$app/Contents/Info.plist")" ]] || {
   echo "Deployment target mismatch: $minimum" >&2
   exit 1
 }
 if LC_ALL=C grep -aFq "$HOME/" "$binary"; then
   echo "Local build path found in executable" >&2
   exit 1
 fi
 version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
 archive="Diskard-$version-build$(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist")-macOS-$(uname -m).zip"
 ditto -c -k --norsrc --keepParent "$app" "$out/$archive"
 (cd "$out" && shasum -a 256 "$archive" > "$archive.sha256")
fi
