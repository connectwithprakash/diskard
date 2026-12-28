#!/bin/bash
set -euo pipefail
[[ ${RUNNER_ENVIRONMENT:-} == github-hosted ]]
sw_vers
spctl --status
file=$(awk '{print $2}' apps/macos/release.sha256)
url="https://github.com/connectwithprakash/diskard/releases/download/$(cat apps/macos/release.tag)/$file"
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
echo "$(cut -d' ' -f1 apps/macos/release.sha256)  $zip" | shasum -a 256 -c -
xattr -p com.apple.quarantine "$zip" | grep Safari
if [[ ! -d "$app" ]]; then open -a 'Archive Utility' "$zip"; sleep 5; fi
xattr -p com.apple.quarantine "$app"
codesign --verify --strict "$app"
test "$(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist")" = "$(plutil -extract CFBundleVersion raw apps/macos/Info.plist)"
osascript -e 'with timeout of 45 seconds' -e 'tell application "Finder" to open (POSIX file "'"$app"'" as alias)' -e 'end timeout' &
for i in {1..12}; do
  sleep 3
  if inspect launch; then exit 0; fi
done
exit 1
