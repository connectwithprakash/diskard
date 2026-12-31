#!/bin/bash
set -euo pipefail
[[ ${RUNNER_ENVIRONMENT:-} == github-hosted ]]
sw_vers
spctl --status
[[ ${RUNNER_OS:-} == macOS && $(uname -m) == arm64 ]]
file=Diskard-1.0.0-build31-macOS-arm64.zip
hash=5ed07e46c1e6ea96d09c207e30990b7b642759413e2ca8725510ae20ac93480e
echo "$hash  $RUNNER_TEMP/b31.zip" | shasum -a 256 -c -
root=$(mktemp -d "$RUNNER_TEMP/download.XXXXXXXX")
cp "$RUNNER_TEMP/b31.zip" "$root/$file"
python3 -m http.server 18731 --bind 127.0.0.1 --directory "$root" &
server=$!
trap 'kill "$server" 2>/dev/null || true' EXIT
sleep 1
kill -0 "$server"
url="http://127.0.0.1:18731/$file"
app="$HOME/Downloads/Diskard.app"
[[ ! -e "$app" && ! -e "$HOME/Downloads/$file" ]]
swiftc probes/macos/FirstOpen.swift -o "$RUNNER_TEMP/inspect"
inspect() { "$RUNNER_TEMP/inspect" "$@"; }
open -a Safari "$url"
for i in {1..10}; do
  sleep 3
  if [[ -d "$app" || -f "$HOME/Downloads/$file" ]]; then break; fi
  inspect download
done
sleep 3
ls -la "$HOME/Downloads"
zip=$(find "$HOME/Downloads" "$HOME/.Trash" -name "$file" -type f 2>/dev/null | head -1 || true)
[[ -n "$zip" ]]
echo "$hash  $zip" | shasum -a 256 -c -
xattr -p com.apple.quarantine "$zip" | grep Safari
if [[ ! -d "$app" ]]; then open -a 'Archive Utility' "$zip"; sleep 5; fi
xattr -p com.apple.quarantine "$app"
codesign --verify --strict "$app"
xcrun stapler validate "$app"
spctl --assess --type execute --verbose=4 "$app"
test "$(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist")" = "$(plutil -extract CFBundleVersion raw apps/macos/Info.plist)"
osascript -e 'with timeout of 45 seconds' -e 'tell application "Finder" to open (POSIX file "'"$app"'" as alias)' -e 'end timeout' &
for i in {1..12}; do
  sleep 3
  if inspect launch; then
    exe=$(ps -p "$(pgrep -x Diskard)" -o comm=)
    cmp "$exe" "$app/Contents/MacOS/Diskard"
    echo "Signed Safari download and Finder welcome verified"
    exit 0
  fi
done
exit 1
