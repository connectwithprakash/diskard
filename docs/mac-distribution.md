# Mac distribution

For 1.0 use the [frozen candidate checklist](launch-1.0.md). The beta procedure below rebuilds the app.

## Historical Beta 4 procedure

The signing key stays on the release Mac. Use a Developer ID Application identity for team WMK84PPNJV with its private key in Keychain. Use Xcode Settings > Accounts > Manage Certificates to create it if required. Save credentials interactively with `xcrun notarytool store-credentials diskard-notary`. Use an app-specific password and team ID or an authorized App Store Connect key. Never put credentials in Git, logs or review prompts.

Run `bash apps/macos/distribute.sh preflight`, then `bash apps/macos/distribute.sh release` from a clean Apple Silicon checkout. Only use the final verified ZIP and sidecar printed by the latter command. The similarly named target/mac preview is ad hoc. Inspect submission.json in the staging directory if Apple rejects the submission.

For future releases, increment the build number and commit the changes. Instead of a standalone release build, run `bash apps/macos/publish.sh mac-v0.9.0-beta.5` for Beta 5. The command signs locally, submits to Apple, validates the staple, verifies a draft, publishes as a prerelease, compares the anonymous download, and pushes the digest and tag to validation/mac-distribution. Check the public launch job separately. If interrupted after tagging, inspect the remote tag and draft before retrying.

[Beta 4 verification](https://github.com/connectwithprakash/diskard/actions/runs/50511179380) confirmed the public ZIP passed Gatekeeper and launched with --demo on macOS 26. [Safari and Finder verification](https://github.com/connectwithprakash/diskard/actions/runs/50512258486) passed on macOS 26.7.3 with ordinary Open consent and both welcome actions visible.

## Stable GitHub download

Stage just the original build 31 ZIP and its SHA-256 sidecar outside Git.
Run the rehearsal against the staged ZIP, then compare both files with the
private originals. The intended download is Diskard-1.0.0-build31-macOS-arm64.zip
under mac-v1.0.0. Keep the Rust v1.0.0 release marked latest for Homebrew.
Create a separate release only after approval. Never promote the testing draft
or run the beta rebuild script. After publication compare the anonymous
download byte for byte and repeat Safari and Finder verification.

## Mac App Store preparation

Run the local container check on an Apple Silicon release Mac.

```sh
bash tests/mac_package_rehearsal.sh "$ARCHIVE"
```

The rehearsal checks the direct download, packages the unchanged app for
/Applications, expands the temporary installer and compares every regular
file. The installer is unsigned and discarded. No Store transaction,
installation or Apple submission occurs.

Before preparing the separate Store export, confirm the app record for
org.diskard.Mac, the team, distribution identities and matching provisioning
profile. Check the Utilities category in Store metadata and the exported
Info.plist. Check sandbox capabilities and the consumable product against
the registered identifiers. Compare source revision, build, resources and
entitlements with the reviewed app. Record signing differences and a new
package digest. Verify the exported package and run the [channel checks](launch-1.0.md)
before requesting approval for submission. Keep automatic release off.
