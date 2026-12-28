#!/bin/bash
# Only for clean, disposable hosted Macs. No user-selected file access or real moves.
set -euo pipefail
[[ ${RUNNER_ENVIRONMENT:-} == github-hosted && ${RUNNER_OS:-} == macOS && $(uname -m) == arm64 ]]
[[ $1 == upgrade || $1 == clean ]]
sw_vers
spctl --status
work=$(mktemp -d "$RUNNER_TEMP/diskard-signed.XXXXXXXX")
app="$work/Diskard.app"
container="$HOME/Library/Containers/org.diskard.Mac"
prefs="$container/Data/Library/Preferences/org.diskard.Mac.plist"
[[ ! -e "$container" ]] && ! pgrep -x Diskard >/dev/null || exit 1
swiftc probes/macos/FirstOpen.swift -o "$work/inspect"
install_build() {
  local build=$1 hash=$2 zip="$RUNNER_TEMP/b$1.zip"
  echo "$hash  $zip" | shasum -a 256 -c -
  [[ ! -e "$app" ]]
  # Apply quarantine to a disposable copy. Never clear quarantine or change Gatekeeper.
  ditto -xk "$zip" "$work"
  [[ $(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist") == "$build" ]]
  [[ $(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist") == org.diskard.Mac ]]
  [[ $(lipo -archs "$app/Contents/MacOS/Diskard") == arm64 ]]
  codesign --verify --deep --strict -R='anchor apple generic and certificate leaf[subject.OU] = "WMK84PPNJV" and certificate leaf[field.1.2.840.113635.100.6.1.13] exists' "$app"
  xcrun stapler validate "$app"
  spctl --assess --type execute --verbose=4 "$app"
  echo "verified build $build"
}
check_pid() {
  pid=$(pgrep -x Diskard)
  [[ $(ps -p "$pid" -o comm=) == "$app/Contents/MacOS/Diskard" ]]
}
quit_demo() {
  check_pid
  osascript -e 'tell application id "org.diskard.Mac" to quit'
  for _ in {1..30}; do if ! kill -0 "$pid" 2>/dev/null; then return; fi; sleep 0.2; done
  exit 1
}
demo() {
  open -n "$app" --args --demo
  sleep 5
  check_pid
  "$work/inspect" demo
}
if [[ $1 == upgrade ]]; then
  install_build 25 ffc8a54ecc7621457a21f37b56b51054147f7bb82f829b7d4a5cc2d357f80e1b
  demo
  osascript -e 'tell application "System Events" to tell process "Diskard" to keystroke "o" using command down'
  sleep 4
  "$work/inspect" downloads
  quit_demo
  [[ $(plutil -extract demoScope raw "$prefs") == '/Sample Mac/Downloads' ]]
  mv "$app" "$work/previous.app"
  echo "build 25 wrote sample Downloads scope"
fi
install_build 26 6041a3186d721ce2a59325998c31dd3f5e3ff817007d40f73101ae14840f3e92
if [[ $1 == clean ]]; then
  xattr -w com.apple.quarantine "0083;$(printf %x "$(date +%s)");DiskardQA;$(uuidgen)" "$app"
  xattr -p com.apple.quarantine "$app"
  osascript -e 'with timeout of 45 seconds' -e 'tell application "Finder" to open (POSIX file "'"$app"'" as alias)' -e 'end timeout' &
  for i in {1..12}; do
    sleep 3
    if "$work/inspect" launch; then
      check_pid
      echo "clean quarantined Finder welcome verified"
      exit 0
    fi
  done
  exit 1
fi
demo
"$work/inspect" downloads
quit_demo
[[ $(plutil -extract demoScope raw "$prefs") == '/Sample Mac/Downloads' ]]
python3 - "$prefs" <<'PY'
import plistlib,sys
with open(sys.argv[1],'rb') as f: prefs=plistlib.load(f)
assert not prefs.get('sample.trash') and not prefs.get('folders')
print('signed upgrade preserved sample Downloads, no simulated moves or live grants')
PY
