#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tag=${1:?Supply mac-vVERSION-beta.N}
plist=apps/macos/Info.plist
version=$(plutil -extract CFBundleShortVersionString raw "$plist")
build=$(plutil -extract CFBundleVersion raw "$plist")
beta=${tag##*.}
[[ $beta =~ ^[1-9][0-9]*$ && $tag == "mac-v$version-beta.$beta" ]]
[[ -z $(git status --porcelain) ]]
sha=$(git rev-parse HEAD)
file=Diskard-$version-build$build-macOS-arm64.zip
mkdir -p target/mac
log=$(mktemp "$PWD/target/mac/release.XXXXXXXX")
bash apps/macos/distribute.sh release | tee "$log"
archive=$(sed -n 's/^Verified release: //p' "$log")
digest=$(cut -d' ' -f1 "$archive.sha256")
[[ $(git rev-parse HEAD) == "$sha" && -z $(git status --porcelain) ]]
verify_download() {
  cmp "$archive" "$1/$file"
  cmp "$archive.sha256" "$1/$file.sha256"
  bash apps/macos/distribute.sh verify "$1/$file" "$digest"
}
git push origin "$sha:refs/tags/$tag"
gh release create "$tag" "$archive" "$archive.sha256" --verify-tag --draft --prerelease --title "Diskard for Mac v$version Beta $beta" --notes "Build $build for Apple Silicon, macOS 14+. Signed with Developer ID and notarized by Apple. Choose Try Demo for fictional data and simulated cleanup. Use My Mac can restore saved access and move real files. Keep Gatekeeper enabled."
draft=$(mktemp -d)
gh release download "$tag" -D "$draft"
verify_download "$draft"
gh release edit "$tag" --draft=false --prerelease --latest=false
public=$(mktemp -d)
for name in "$file" "$file.sha256"; do
  curl --retry 4 --retry-all-errors -fLsS "https://github.com/connectwithprakash/diskard/releases/download/$tag/$name" -o "$public/$name"
done
verify_download "$public"
cp "$archive.sha256" apps/macos/release.sha256
echo "$tag" >apps/macos/release.tag
git add apps/macos/release.sha256 apps/macos/release.tag
git commit -m "test(mac): verify public $tag on hosted macOS" -- apps/macos/release.sha256 apps/macos/release.tag
git push origin HEAD:refs/heads/validation/mac-distribution
