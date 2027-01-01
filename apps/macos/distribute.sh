#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
team=WMK84PPNJV
profile=diskard-notary
src=$PWD/apps/macos
out=$PWD/target/mac
version=$(plutil -extract CFBundleShortVersionString raw "$src/Info.plist")
build=$(plutil -extract CFBundleVersion raw "$src/Info.plist")
name=Diskard-$version-build$build-macOS-arm64.zip
fail() { echo "$*" >&2; exit 1; }

check_app() {
  local app=$1 details
  local expected="$src/Info.plist"
  if [[ ${2:-} == 5ed07e46c1e6ea96d09c207e30990b7b642759413e2ca8725510ae20ac93480e ]]; then expected="$src/../../fastlane/build31.plist"; fi
  cmp "$expected" "$app/Contents/Info.plist"
  [[ $(lipo -archs "$app/Contents/MacOS/Diskard") == arm64 ]] || fail "Expected Apple Silicon"
  codesign --verify --strict --verbose=2 -R="anchor apple generic and certificate leaf[subject.OU] = \"$team\" and certificate leaf[field.1.2.840.113635.100.6.1.13] exists" "$app"
  details=$(codesign -dv --verbose=4 "$app" 2>&1)
  grep -q '^Timestamp=' <<<"$details" || fail "Missing timestamp"
  grep -q 'flags=.*runtime' <<<"$details" || fail "Missing hardened runtime"
  codesign -d --entitlements - --xml "$app" 2>/dev/null | python3 -c 'import plistlib,sys
with open(sys.argv[1],"rb") as f:
    if plistlib.load(f) != plistlib.loads(sys.stdin.buffer.read()): sys.exit("Unexpected entitlements")' "$src/sandbox.plist"
}
verify() {
  local zip=$1 dest
  [[ ${#2} == 64 && $(shasum -a 256 "$zip" | cut -d' ' -f1) == "$2" ]] || fail "SHA-256 mismatch"
  dest=$(mktemp -d)
  ditto -xk "$zip" "$dest"
  local app="$dest/Diskard.app"
  check_app "$app" "$2"
  xcrun stapler validate "$app"
  spctl --assess --type execute --verbose=4 "$app"
  if [[ ${3:-} == launch ]]; then
    [[ ${RUNNER_ENVIRONMENT:-} == github-hosted ]] || fail "Requires disposable runner"
    open -n "$app" --args --demo
    sleep 5
    local pid
    pid=$(pgrep -x Diskard)
    python3 - "$pid" "$app/Contents/MacOS/Diskard" <<'PYTHON'
import os, subprocess, sys
cmd = subprocess.check_output(["ps", "-ww", "-p", sys.argv[1], "-o", "command="], text=True).strip()
print("Hosted launch:", cmd)
exe, separator, _ = cmd.partition(" --demo")
if not separator or not os.path.samefile(exe, sys.argv[2]):
    sys.exit("Demo process mismatch")
PYTHON
  fi
}
case ${1:-} in
  verify) verify "${2:?ZIP required}" "${3:?expected digest required}" "${4:-}"; exit ;;
  preflight|release) ;;
  *) fail "Usage: distribute.sh preflight | release | verify ZIP SHA256 [launch]" ;;
esac
[[ $(uname -m) == arm64 ]] || fail "Use Apple Silicon"
identities=$(security find-identity -v -p codesigning | awk -v team="($team)" '/Developer ID Application:/ && index($0,team) { print $2 }')
[[ $identities =~ ^[A-Fa-f0-9]{40}$ ]] || fail "Expected exactly one valid Developer ID Application identity for $team"
xcrun notarytool history --keychain-profile "$profile" >/dev/null
[[ $1 == release ]] || exit 0
[[ -z $(git status --porcelain) ]] || fail "Commit changes before distribution"
bash "$src/build.sh" --preview
stage=$(mktemp -d "$out/signing.XXXXXXXX")
ditto -xk "$out/$name" "$stage"
cd "$stage"
app=$stage/Diskard.app
codesign --force --sign "$identities" --options runtime --timestamp --entitlements "$src/sandbox.plist" "$app"
check_app "$app"
ditto -c -k --norsrc --keepParent "$app" submission.zip
xcrun notarytool submit submission.zip --keychain-profile "$profile" --wait --output-format json >submission.json
[[ $(plutil -extract status raw submission.json) == Accepted ]] || fail "Check $stage/submission.json"
xcrun stapler staple "$app"
ditto -c -k --norsrc --keepParent "$app" "$name"
shasum -a 256 "$name" >"$name.sha256"
verify "$stage/$name" "$(cut -d' ' -f1 "$name.sha256")"
echo "Verified release: $stage/$name"
