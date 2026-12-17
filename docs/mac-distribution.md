# Mac Beta 4 release

The signing key stays on the release Mac. Use a Developer ID Application identity for team WMK84PPNJV with its private key in Keychain. Use Xcode Settings > Accounts > Manage Certificates to create it if required. Save credentials interactively with `xcrun notarytool store-credentials diskard-notary`. Use an app-specific password and team ID or an authorized App Store Connect key. Never put credentials in Git, logs or review prompts.

Run `bash apps/macos/distribute.sh preflight`, then `bash apps/macos/distribute.sh release` from a clean Apple Silicon checkout. Only use the final verified ZIP and sidecar printed by the latter command. The similarly named target/mac preview is ad hoc. Inspect submission.json in the staging directory if Apple rejects the submission.

Create the mac-v0.9.0-beta.4 prerelease draft from the exact signing commit. Redownload both assets and compare them with the verified local files. Publish as a prerelease, keeping CLI latest unchanged. Copy the verified sidecar to apps/macos/beta4.sha256 and push the committed digest to validation/mac-distribution-beta4. Confirm the public verification step ran on the expected SHA. Without a digest the workflow runs only an ad hoc rejection test.

The hosted runner checks the digest, signature, team, entitlements, staple, Gatekeeper and a surviving demo process. Also test a fresh Safari download and Finder launch on an independent Mac. Record normal consent separately. Stop on any security block. Promote the reviewer prompts only after the release checks succeed.
