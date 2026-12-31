#!/bin/bash
# Read-only with respect to Git, distribution services and the input archive.
set -euo pipefail
cd "$(dirname "$0")/.."
archive=${1:?Provide the absolute path of the frozen build 31 ZIP}
name=Diskard-1.0.0-build31-macOS-arm64.zip
sha=5ed07e46c1e6ea96d09c207e30990b7b642759413e2ca8725510ae20ac93480e
[[ $archive == /* && ${archive##*/} == "$name" && -f "$archive" ]]
printf '%s  %s\n' "$sha" "$name" | cmp - "$archive.sha256"
bash apps/macos/distribute.sh verify "$archive" "$sha"
python3 tests/release_versions.py --tag v1.0.0
cargo build --locked --release --target aarch64-apple-darwin -p diskard
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/tests" "$work/target/debug"
cp tests/interactive_smoke.py "$work/tests/"
tar -czf "$work/diskard-aarch64-apple-darwin.tar.gz" -C target/aarch64-apple-darwin/release diskard
(
  cd "$work"
  file=diskard-aarch64-apple-darwin.tar.gz
  shasum -a 256 "$file" > "$file.sha256"
  shasum -a 256 -c "$file.sha256"
  tar -xzf "$file" -C target/debug
  [[ $(target/debug/diskard --version) == 'diskard 1.0.0' ]]
  python3 tests/interactive_smoke.py
)
echo 'Verified frozen Mac ZIP and extracted Apple Silicon CLI/TUI'
