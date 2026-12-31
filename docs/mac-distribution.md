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

## Fastlane Store signing

Use a trusted Apple Silicon checkout with Xcode, Python 3, Ruby 4 and Bundler 4.
Run `bundle install` from the repository root. Keep the Match repository private.
Set MATCH_GIT_URL in the ignored fastlane/.env.default to the SSH URL of the private
apple-signing repository. The lanes use main. Use a repository-specific
SSH identity for local signing. Supply MATCH_PASSWORD through a
secure local secret manager. Never commit or paste these inputs in chat.

1. Verify that org.diskard.Mac is registered under the intended team and
   check existing certificates for expiry. Confirm the App Store Connect
   record, sandbox capabilities and consumable. Test with
   `python3 fastlane/test_store.py` and inspect `bundle exec fastlane lanes`.
2. Only for approved first-time setup, set APP_STORE_CONNECT_API_KEY_PATH
   to a Fastlane API JSON file outside the checkout. Use an authorized team
   key. Run `DISKARD_BOOTSTRAP=org.diskard.Mac bundle exec fastlane mac bootstrap`.
   This can create certificates and the explicit Mac profile and write to the
   shared encrypted repository. Inspect the change. Never reset encryption,
   revoke a sibling app's certificates or run nuke to recover missing access.
3. For ordinary packaging, remove the bootstrap flag and API key from the
   environment. Set DISKARD_ZIP to the absolute frozen ZIP path. Run
   `bundle exec fastlane mac package`. Match reads existing assets and installs
   them locally. The lane verifies the pinned archive and signs a separate
   temporary copy. The local result goes under target/store with a checksum.
   No lane uploads, submits for review or publishes.
4. Require a successful signed run before claiming Store readiness. Inspect
   the exported profile, entitlements, installer signature and checksum.
   Validate with Apple only after separate authorization. Keep the direct
   ZIP and Store package as separate artifacts and repeat channel testing.

The profile checks target this team's current App ID prefix. A different
prefix, missing profile, expired certificate or ambiguous signing identity
requires manual inspection before retrying.

## GitHub Actions delivery

The [Apple delivery workflow](../.github/workflows/apple-delivery.yml) runs
manually from main once integrated. Select exactly one operation. Enter
its name, one space and the full reviewed main SHA as confirmation. Inspect
the dispatch and revision before approving the environment. Approval is
separate from the Rust Release Please flow. Never merge the release PR
to test delivery.

| Operation | Environment | Effect |
| --- | --- | --- |
| check | None | Test request validation, profile selection and mock delivery without credentials |
| match-setup | diskard-match-setup | Create missing Mac App Store signing assets and write encrypted Match storage |
| store-validate | diskard-store | Sign the Store copy and send the installer to Apple for validation |
| store-upload | diskard-store | Build, validate and upload the same package to App Store Connect. No review submission or production release |
| sign-next | diskard-developer-id | For builds above 31 only, import Developer ID, sign, notarize and stage a separate private draft |
| github-publish | diskard-github-release | Publish the exact frozen build 31 ZIP and checksum after verifying a new draft. Preserve the Rust latest release |

The Store and public promotion paths deliberately pin build 31. For a
later candidate update the source, asset, digest, version, package paths
and tests together after independent review. The future signing job cannot
promote a draft. Keep the existing QA draft unpublished.

### Protected inputs

Use main-only deployment rules and required reviewer approval on all four
environments. The owner can approve their own run. Use the environment
settings page for secret entry. Never pass secrets as dispatch inputs.
The direct promotion environment requires no Apple secrets.

In each of the other three environments configure these entries.

| Kind | Name | Value |
| --- | --- | --- |
| Secret | MATCH_GIT_URL | SSH URL of the private apple-signing repository |
| Secret | MATCH_PASSWORD | Existing Match encryption password |
| Secret | MATCH_GIT_PRIVATE_KEY | Unique SSH deploy key per environment. Only setup has write access |
| Secret | APP_STORE_CONNECT_API_KEY | Base64 of the team API key file, matching the identifiers below |
| Variable | ASC_KEY_ID, ASC_ISSUER_ID | App Store Connect team key identifiers |

Check the registered identifier before setup. The future signing job also
requires a valid Developer ID Application certificate and its private key
in Match. Use controlled Match import for that identity separately. Never
reset shared encryption or revoke a certificate to repair a missing secret.
CI keychains live on disposable runners. Do not attach signing materials
or private packages to a public workflow as artifacts.

Before public promotion verify that the source commit is still reachable,
that the GitHub tag is unused and that the Rust release should stay latest.
If the run fails after creating a draft or publishing, inspect the new
release, public downloads and tag before any retry. Do not repurpose the
multi-build QA draft.

### Verify the hosted setup without triggering delivery

From a trusted checkout with GitHub CLI access to Diskard environment
metadata, run `python3 fastlane/check_environments.py`. This checks the four
environments, owner reviewer, main branch rule and workflow registration.
A nonzero exit means an input is missing or the audit could not complete.
A zero exit confirms configuration metadata only.

Each signing environment has a separate deploy key scoped to apple-signing.
Only diskard-match-setup may write. For rotation, replace one key at a time
and verify its access before removing its predecessor. Check the pinned SSH
host key against GitHub metadata on rotation. Keep Actions disabled on the
storage repository.

Use the new Match encryption password across these three environments.
Use the same Apple team key and matching issuer and key IDs for the API.
The first setup writes new encrypted signing assets. Before running it,
review the Apple team's existing certificate inventory and limits. An empty
Match repository cannot recover an existing private key. Do not invalidate
other apps' certificates to make room.
