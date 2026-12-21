# Beta 9 candidate · 0.9.0 build 16

## What to try

In Demo, open Documents, search Field notes and inspect one PDF. Check Include in cleanup. Change the search, verify the hidden count, review the full path and cancel. Repeat with a photo or movie. Confirm only a simulation. Restore sample items from Demo Mode. Nothing in Demo establishes real permission or recovery behavior.

In a disposable Mac only, put different contents in Documents/Trip/twin.txt and Desktop/Trip/twin.txt. Scan, select exactly one and review both the folder and filename. Cancel at review and at the folder prompt separately. Confirm only after starting a new review. Check the untouched copy byte for byte. Restore from Trash via Finder, keep both when the name is occupied, and rescan. Never empty Trash as a test step.

## Scope

UC01 to UC03 expand manual selection to supported documents, media, archives and installers in six standard home folders. No new automatic suggestions. Custom roots outside these folders, unsupported extensions and unverified managed content stay inspection only. Existing verified Xcode and npm rules remain separate. Recheck the file before executing. A restored read grant requests the containing folder for each ordinary file, once per distinct folder. Authorization alone never adds other files to a plan.

## Build 15 review disposition

Read the original 12 lanes and lead summary (045347) with the two follow-up lanes and addendum (164624). Keep historical reports intact. Seven of 36 formally rated checks passed. The other 29 remain unrated. Carry the [individual engineering checks](beta8-verification.md) forward as scenarios, never as scores for a new build.

- A01 and D01 describe one issue. The receipt had independent accessible rows but no selection binding. Give the list a single current result keyed to file identity. This does not choose retry targets. Check mixed, successful and single outcomes. Repeat from both entry paths with keyboard navigation and VoiceOver enabled.
- Keep DK-007 open for independent spoken verification. Preserve one status, size and path per item. Test Escape from Review from both the extension field and the review button before changing focus behavior.
- UX01 has zero, singular and plural observations. Preserve the count tests. Follow-up observed six history points after relaunch and a 1,000,000-byte change. Three warm Demo refreshes had a 3,370 ms median including automation. Do not use that as a live scan benchmark.
- Preserve explicit simulation language, named restore menu, scope separation, exact hidden selection and retry limited to failures. No confirmed high-severity issue in Demo. Live coverage is separate.

## Stable release decision

Hold v1.0. Account for all 36 checks with fresh evidence or a documented reason for inapplicability. Never waive a required story because a reviewer lacked a test environment. Route remaining work by environment.

| Environment | Evidence required before sign-off |
| --- | --- |
| Prepared accessibility Mac | H01 to H03. Keyboard-only traversal and return focus, spoken outcomes in both directions, contrast, Reduce Motion, enlarged text, final row and populated tray at both display scales. |
| Disposable Mac | UC01 to UC04. Saved permission denial and regrant through actual panels, identity replacement, real cloud placeholders, Finder recovery and collisions, partial completion, interruption and restart. |
| Matched performance and offline environment | H04 and H05. 100,000 entries, sustained navigation, cancellation feedback, memory and CPU, offline core workflow and observed network behavior. |
| Signed release candidate | H06. Unaided first launch, clean install and upgrade, settings migration, support and privacy links, store review and free listing verification at launch. |

H07 tips remain optional. Defer future features in the roadmap. Record any residual cosmetic issue with impact and a retest decision.

## Engineering results

- [Baseline VM run](https://github.com/connectwithprakash/diskard/actions/runs/50786729255) passed on macOS 26 and macOS 15 Intel. The nested grant and recovery probe passed on both before eligibility changed.
- 55 Rust workspace tests passed offline. The build 16 native rerun completed through B04/B07, all 12 scope, size and appearance combinations, three immediate edits and the long Unicode inspector. A prior run exited zero with an incomplete log. Require final markers.
- Native receipt test focused the table directly and sent window-local arrow keys. Selection and independent accessibility row counts passed for two successes, mixed outcomes and one success (2, 2, 1). The mixed capture showed a distinct highlighted first row. Tab entry and spoken announcements remain open.
- [Expanded native VM run](https://github.com/connectwithprakash/diskard/actions/runs/50787356445) passed on macOS 26 and macOS 15 Intel at 7a2eb82. Both logs explicitly confirmed nested selection, untouched twin, restored identity, cancellation and final B04/B07 markers. These jobs exercised the production cleanup logic with disposable files. Build metadata, additional local tests and documentation changed afterward. This is not validation of a distributed archive.

## Expanded build 16 candidate

The earlier UC run predates EX01-05. Use the later commit and logs for these stories. No signed download has been promoted.

- EX01. From Overview choose Explore, then Duplicates and Compare files. Sample Mac contains three simulated matching PDFs. Review the two proposed copies and the retained path. Changing tabs or closing the sheet cancels discovery. In live mode only eligible nonempty local files are compared. Matches use file data bytes, not tags or other metadata. Inspect paths before selecting. A manual selection made outside Duplicates does not imply that any other copy has been verified.
- EX02. Large files & installers offers supported personal files at least 100 MB and DMG or PKG files last modified over 90 days ago. Check Hide, Show hidden and Unhide. Review stays explicit. Inaccessible items are omitted, so no results does not establish a complete disk search.
- EX03. In live Settings select daily or weekly. The next due time is persisted. The timer checks every minute while the window is open. Return to Overview with no active plan or receipt to allow refresh. Disable and restart to check persistence. A low-space label appears below 10 GB. No login item, background helper, automatic cleanup or notification permission. Scheduled refresh does not add a manual history point.
- EX04. Compare category tiles with the list, including a category too small to label. Activate either representation and verify the same category opens. Local screenshots cover light and dark sample maps.
- EX05. Settings checks the store only on request for the consumable org.diskard.Mac.tip.coffee. A second explicit action uses the store price. The test configuration is excluded from Diskard.app. Verify availability, cancellation, approval pending, delayed completion and an actual sandbox purchase on a signed store build. No production product or price was created.
- Local evidence includes all 56 Rust tests and the native suite through B04/B07. The new cases cover stale keeper rejection, same-size different content, protected keeper selection, scheduled scan deferral, old installers, map area and the demo duplicate count.

At c8a5e5e the [dedicated recovery workflow](https://github.com/connectwithprakash/diskard/actions/runs/50800815750) passed both architectures including EX01 restored bytes and retained copy, EX01-04 and final B04/B07. [Mac StoreKit tip simulation](https://github.com/connectwithprakash/diskard/actions/runs/50799723640) executed one app-hosted XCTest on Apple Silicon with zero failures. This proves a simulated consumable transaction in a dedicated host, not the Diskard purchase UI or App Store configuration. Earlier combined runs include failed payment experiments. No release workflow was triggered. Formatting and strict workspace Clippy passed locally.
