# Mac distribution

For 1.0 use the [frozen candidate checklist](launch-1.0.md). The beta procedure below rebuilds the app.

## Historical Beta 4 procedure

The signing key stays on the release Mac. Use a Developer ID Application identity for team WMK84PPNJV with its private key in Keychain. Use Xcode Settings > Accounts > Manage Certificates to create it if required. Save credentials interactively with `xcrun notarytool store-credentials diskard-notary`. Use an app-specific password and team ID or an authorized App Store Connect key. Never put credentials in Git, logs or review prompts.

Run `bash apps/macos/distribute.sh preflight`, then `bash apps/macos/distribute.sh release` from a clean Apple Silicon checkout. Only use the final verified ZIP and sidecar printed by the latter command. The similarly named target/mac preview is ad hoc. Inspect submission.json in the staging directory if Apple rejects the submission.

For future releases, increment the build number and commit the changes. Instead of a standalone release build, run `bash apps/macos/publish.sh mac-v0.9.0-beta.5` for Beta 5. The command signs locally, submits to Apple, validates the staple, verifies a draft, publishes as a prerelease, compares the anonymous download, and pushes the digest and tag to validation/mac-distribution. Check the public launch job separately. If interrupted after tagging, inspect the remote tag and draft before retrying.

[Beta 4 verification](https://github.com/connectwithprakash/diskard/actions/runs/50511179380) confirmed the public ZIP passed Gatekeeper and launched with --demo on macOS 26. [Safari and Finder verification](https://github.com/connectwithprakash/diskard/actions/runs/50512258486) passed on macOS 26.7.3 with ordinary Open consent and both welcome actions visible.
