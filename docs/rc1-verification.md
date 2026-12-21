# RC1 verification ledger

**Hold RC1 designation.** Feature scope is frozen. The reference is [Beta 10 build 17](beta10-design-review.md) at 552fb18, with [the published checksum](../apps/macos/release.sha256). These checks supplement the independent reviews. Repeat artifact-specific checks on the signed RC before promotion.

| Gate | Evidence on hand | Remaining evidence |
| --- | --- | --- |
| Offline core | Build 17 native test executable passed with network operations denied on macOS 26.6.2. Local loopback bind failed with permission denied. The signed app has sandbox, user-selected read/write and app-scoped bookmark entitlements only. | First launch and relaunch of the actual quarantined archive on a disconnected disposable Mac. A process restriction leaves system services online. |
| Accessibility | Network-denied window checks cover search selection, receipt keyboard selection and accessibility rows. | Actual VoiceOver speech, Tab entry, modal exit and sidebar contrast. |
| Cloud | Synthetic SF_DATALESS, remote status and marker checks. | Genuine provider eviction and unchanged residency after scan, comparison and preview attempts. |
| Compatibility | The signed executable reports minos 14.0 via vtool. Hosted source tests passed on 15 Intel and 26 Apple Silicon. | Fresh and upgrade launches on macOS 14 Apple Silicon. The release ZIP is arm64 only. |
| Tips | Hosted XCTest simulation passed. App and configuration both reference org.diskard.Mac.tip.coffee. | Product availability and approved StoreKit sandbox transaction on the store build. Omit the tip surface if unresolved per H07. Never make a real purchase for testing. |
| Review | Coordinator and 12 assignments target build 17. | Triage current-run evidence, preserve unrated checks and resolve P0/P1 before promotion. |
| Performance | Two full-volume orders passed. The 100k synthetic refresh median increased by 42 ms. | Repeat paired runs against build 17 on matched hardware, retaining outliers. |

## Repeatable local check

Run `bash apps/macos/build.sh --offline-test` on a Mac in a graphical session. Compilation precedes network denial. Verify RC01, RC02, the 12 window combinations, all three receipt cases and the final B04 B07 message. Use one window test process at a time. This builds a local test app. Keep the public ZIP separate.

## Controlled handoff

Record build, ZIP digest, OS, architecture, fixture, observed outcome and sanitized evidence per check. Keep these steps separate from the Demo review. Use disposable profiles and invented data only.

1. On a clean macOS 14 Apple Silicon snapshot, download through Safari. Verify the checksum and preserve quarantine. Disconnect the guest network before Finder launch. Record Gatekeeper behavior without overrides. Try Demo, search, cancel, simulate mixed failure, retry and restore. Relaunch. Repeat with a synthetic scope, testing read access and refresh only.
2. From a separate snapshot, save a synthetic scope and history in build 17 with an unconfirmed plan. Quit and launch the candidate. Check the correct mode, history scope and consent. Verify no move, new grant or plan execution occurred.
3. With VoiceOver already enabled in a test profile, tab into a mixed Demo receipt. Navigate Down, Down, Up. Record exact speech for status, path and amount, then dismiss and verify focus. Repeat for same-name entries, compact and standard sizes and both appearances. Keep speech and keyboard evidence distinct.
4. In a dedicated provider test account prepare two identical local documents and a third evicted copy. Confirm eviction via metadata before testing. Scan the fixture and try duplicate discovery. Verify the evicted entry cannot preview or enter a plan. Recheck residency and provider transfer evidence without opening its contents. Repeat eviction between selection and review. Stop before moving anything.
5. On the store candidate use only an approved test storefront and test identity. Verify localized price, cancel, pending, verified completion, relaunch and offline fallback. Confirm every free feature remains available. Stop if the environment could charge a real account.

Before RC sign-off verify support and privacy links, release notes, minimum OS, checksum, entitlements, notarization for direct distribution and fresh install evidence. Keep all Beta 10 scores with their original build.

RC01 and RC02 passed locally on macOS 26.6.2 with all 12 window combinations, receipt counts 2/2/1 and final recovery marker. The synthetic leaf and ancestor remained unavailable and the two resident duplicates retained their expected keeper. No production code changed.
