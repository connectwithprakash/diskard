# RC1 verification ledger

[Build 26 private stabilization](build26-verification.md) and [build 26 matrix](build26-matrix.csv)

[Build 25 product audit](product-audit.md) and [RC1 verification matrix](rc1-matrix.csv)

[Build 25 private candidate and focused retest](build25-verification.md)

[Build 24 private candidate and outstanding gates](build24-verification.md)

**Hold RC1 designation.** See [public Beta 14 build 21 verification and remaining gates](rc1-review.md) and the [public build 20 evidence](build20-verification.md).

## Historical build 18 baseline

Feature scope is frozen. The reference is [Beta 11 build 18](beta11-verification.md) at e2826f4, with the checksum recorded for that release. These checks supplement the independent reviews. Repeat artifact-specific checks on the signed RC before promotion.

| Gate | Evidence on hand | Remaining evidence |
| --- | --- | --- |
| Offline core | Build 18 native test executable passed with network operations denied on macOS 26.6.2. Local loopback bind failed with permission denied. The signed app has sandbox, user-selected read/write and app-scoped bookmark entitlements only. | First launch and relaunch of the actual quarantined archive on a disconnected disposable Mac. A process restriction leaves system services online. |
| Accessibility | Network-denied window checks cover search selection, receipt keyboard selection and accessibility rows. | Actual VoiceOver speech, Tab entry, modal exit and sidebar contrast. |
| Cloud | Synthetic SF_DATALESS, remote status and marker checks. | Genuine provider eviction and unchanged residency after scan, comparison and preview attempts. |
| Compatibility | The signed executable reports minos 14.0 via vtool. Build 18 public download and Finder launch passed on macOS 26. Earlier build 17 source tests covered Intel macOS 15. | Fresh and upgrade launches on macOS 14 Apple Silicon. The release ZIP is arm64 only. |
| Tips | Build 17 hosted XCTest simulation passed. App and configuration both reference org.diskard.Mac.tip.coffee. | Product availability and approved StoreKit sandbox transaction on the store build. Omit the tip surface if unresolved per H07. Never make a real purchase for testing. |
| Review | Build 18 reviewed by 12 roles with one Quality Lead. Seven of 36 rated, six passed, one failed. | Repeat the no-wait input, chart and discovery checks independently. Preserve the 29 open checks. |
| Performance | Build 17 versus 16 passed two full-volume orders. The 100k synthetic refresh median increased by 42 ms. | Repeat paired runs against build 18 on matched hardware, retaining outliers. |

## Repeatable local check

Run `bash apps/macos/build.sh --offline-test` on a Mac in a graphical session. Compilation precedes network denial. Verify RC01, RC02, the 12 window combinations, all three receipt cases and the final B04 B07 message. Use one window test process at a time. This builds a local test app. Keep the public ZIP separate.

## Controlled handoff

Record build, ZIP digest, OS, architecture, fixture, observed outcome and sanitized evidence per check. Keep these steps separate from the Demo review. Use disposable profiles and invented data only.

1. On a clean macOS 14 Apple Silicon snapshot, download through Safari. Verify the checksum and preserve quarantine. Disconnect the guest network before Finder launch. Record Gatekeeper behavior without overrides. Try Demo, search, cancel, simulate mixed failure, retry and restore. Relaunch. Repeat with a synthetic scope, testing read access and refresh only.
2. From a separate snapshot, save a synthetic scope and history in build 18 with an unconfirmed plan. Quit and launch the candidate. Check the correct mode, history scope and consent. Verify no move, new grant or plan execution occurred.
3. With VoiceOver already enabled in a test profile, tab into a mixed Demo receipt. Navigate Down, Down, Up. Record exact speech for status, path and amount, then dismiss and verify focus. Repeat for same-name entries, compact and standard sizes and both appearances. Keep speech and keyboard evidence distinct.
4. In a dedicated provider test account prepare two identical local documents and a third evicted copy. Confirm eviction via metadata before testing. Scan the fixture and try duplicate discovery. Verify the evicted entry cannot preview or enter a plan. Recheck residency and provider transfer evidence without opening its contents. Repeat eviction between selection and review. Stop before moving anything.
5. On the store candidate use only an approved test storefront and test identity. Verify localized price, cancel, pending, verified completion, relaunch and offline fallback. Confirm every free feature remains available. Stop if the environment could charge a real account.

Before RC sign-off verify support and privacy links, release notes, minimum OS, checksum, entitlements, notarization for direct distribution and fresh install evidence. Keep all Beta 10 scores with their original build.

RC01 and RC02 passed locally on macOS 26.6.2 with all 12 window combinations, receipt counts 2/2/1 and final recovery marker. The synthetic leaf and ancestor remained unavailable and the two resident duplicates retained their expected keeper. No production code changed.

## Build 18 follow-up, local source only

All 13 reports in run 11B06EA4-3898-46E6-85E4-D4B12DDE95ED matched the Obsidian manifest. The Quality Lead documented four missed first edits in ten usable trials, five lost chart selections, and an unresolved keyboard route to the independent visibility buttons. The monitor remains active for new evidence.

| Retest | Local evidence | Independent exit criterion |
| --- | --- | --- |
| DK-002 | Removing the editor-ready wait exposed a missed input. The returning Overview category now accepts plain typing at the saved range while its editor mounts. The test sends a real window key event immediately after the category action. | On the signed candidate repeat Command-6 and immediate typing with a physical keyboard, including rapid category changes and extension focus. No missing or misdirected input. |
| History | Check both endpoints in SelectedScanFirst and SelectedScanLast. The test checks hit targets and directly dispatches pointer events to the plot in a fixture window. Option plus Left or Right steps between actual scans. | Repeat with normal foreground clicks, dense clusters, large gaps, range changes, VoiceOver and keyboard-only navigation. |
| Discovery | Both named actions passed focused Space. Review warning precedes long paths and the Clear plan accessibility name now matches the label. | Establish independent Tab entry and focus after Hide and Unhide. Confirm long warnings and the last row at both display scales. |

Keep the public checksum pinned to build 18. The local work has no release designation. Before promotion, assign a fresh build number and repeat the signed artifact gates. The earlier hosted permission, recovery, performance and StoreKit checks do not certify these edits.

Final local run: 58 workspace tests and 11 browser tests passed. The network-denied native suite completed all 12 window cases, 10 of 10 immediate replacements, both endpoint assertions, both focused visibility actions and all three receipt cases.

## Build 19 private review

Source c0d477f, version 0.9.0 (19), Apple Silicon. SHA-256 of the notarized and stapled ZIP is `9a800e5869e7b51ab6b2c50efaa72cd01c28074fac113da020a21eca73e0cd9d`. The public release pins still identify Beta 11. The Developer ID signature, entitlements, archive integrity, ticket and Gatekeeper checks passed. The copy in Review Builds matched after readback. Remote hydration and actual launch are separate checks.

Local validation passed formatting, strict Clippy, 58 Rust and 11 browser tests. The network-denied native executable finished all 12 window cases, both persistent plot selections, ten immediate edits, the receipt checks, focused Hide and Unhide and the final recovery marker. This uses synthetic inputs. No real payment or personal cleanup was performed.

Hosted checks are configured for the validation branch with e2826f4 as the comparison revision. Until those jobs execute, do not transfer earlier hosted performance, permission, recovery or StoreKit results to build 19. [GitHub retired its macOS 14 image](https://github.com/actions/runner-images/issues/13518). Keep macOS 14 first launch, upgrade and disconnected launch on a separate disposable guest. Use a provider test account for real eviction and a prepared accessibility profile for physical keyboard and speech. Preserve the existing controlled handoff above.

## Beta 12 build 19 public verification

[GitHub prerelease](https://github.com/connectwithprakash/diskard/releases/tag/mac-v0.9.0-beta.12) at c0d477f. The public ZIP matched the signed archive byte for byte. Hosted macOS 26 passed [Safari download and Finder launch](https://github.com/connectwithprakash/diskard/actions/runs/50975967067) with quarantine intact through the welcome screen and [distribution and Demo launch](https://github.com/connectwithprakash/diskard/actions/runs/50975962131). Independent reviewer findings and controlled live testing remain separate.

## Build 22 private candidate

Source be7aeda, arm64 0.9.0 (22). Signed and timestamped with Developer ID, checked against the expected team and entitlements, notarized and stapled. The extracted ZIP passed signature, ticket and Gatekeeper verification. Its SHA-256 matched the local bodhi project copy after readback.

`0be1e4ea882ce6abb17d4887cff2f4fc5984019520a374a7bd276826c23816c9`

The native controller attached to the signed staging app on the development Mac. Process path matched. Return entered Demo. Start scan with a retained sample scope produced categories and the History row opened the 30 day view with no matching scans. This covers controller readiness on one host only. No saved state was cleared. Independent review must verify its own copy and host. Public release pins remain build 21.

[Isolated run](https://github.com/connectwithprakash/diskard/actions/runs/52003205794) uses 0472b71. Application files match be7aeda except the public distribution pins. The sandboxed scene uses fresh Demo state. The network-denied test process leaves OS services online.

### Build 22 disposition

- [Initial matrix](https://github.com/connectwithprakash/diskard/actions/runs/52003205794). Both macOS 26.7.3 and 15.8.3 completed Return through sample results, process network denial, 12 window cases and recovery. Only 26 completed four Settings round trips and Review cancellation. Neither verified a VoiceOver phrase.
- [Focus diagnostic](https://github.com/connectwithprakash/diskard/actions/runs/52006403593). On 15 the first Settings window remained visible for 60 polls at 50 ms while the app was active. [Queued key pair](https://github.com/connectwithprakash/diskard/actions/runs/52008896140) reproduced the failure. Settings was closable. The test found no lowercase w equivalent among direct submenu items. Physical keyboard behavior remains unverified.
- [Menu comparison](https://github.com/connectwithprakash/diskard/actions/runs/52011800926) could not acquire an arm64 runner in three attempts. The experiment on the validation branch is excluded from the signed candidate. Compare standard menu preservation and explicit close on a disposable macOS 15 host before adopting either. The local desktop later locked and the fixture now reports that condition explicitly.
- Hold RC1 pending RC07 and the outstanding controlled gates. No private transfer counts as a quarantined first launch.

## Build 23 private verification

Source 7d18a31. Apple Silicon 0.9.0 (23). Developer ID signing, expected team, entitlements, timestamp, notarization, staple validation and Gatekeeper assessment of the extracted archive passed. The private copy in the bodhi project matched after readback. Confirm hydration and digest again on the other Mac. Public pins still identify build 21.

`Diskard-0.9.0-build23-macOS-arm64.zip`

`ad65e81afd2c8d1f0c2986877522bdca6184500af20bdb94ed713806874d30a6`

- RC08. The [isolated matrix](https://github.com/connectwithprakash/diskard/actions/runs/52057989594) passed on macOS 15 and 26. Each OS exercised two processes and eight Settings cycles, Command-O, Review cancellation and reopen, 12 network-denied window cases, 13 immediate edits and receipt counts 2/2/1. In six Documents renders per OS the 42.5 MB guide ranked first with unchanged identity and both staged keys preserved. Full paths remain available for inspection. Local cached images omit sidebar material. These checks do not measure first-time discoverability.
- HT03. Each OS exercised 548 model combinations of preview and pin with 2, 12 and 20 points. The native click and keyboard checks passed separately. Physical hover, keyboard focus rings and spoken feedback require a prepared foreground session.
- Local workspace tests passed (59). A release-mode synthetic query over 1.2 million equal-sized files returned pages 0, 6000 and 11999 in 65.9, 109.4 and 50.4 ms respectively. These are single Rust queries. They exclude scanning, UI work and energy measurement.
- [StoreKit simulation](https://github.com/connectwithprakash/diskard/actions/runs/52057721768) passed. Keep real product availability and sandbox approval open. No real purchase was attempted.
- [Disposable recovery](https://github.com/connectwithprakash/diskard/actions/runs/52057721784) on 15 and 26 verified grants, selective Trash, duplicate keeper, restored bytes and identity, scoped history persistence and erasure. These probes ran on the first build 23 revision before the History hover adjustment. The superseded initial scene run was cancelled. The final scene run above covered the updated implementation.

### Volume comparison

[Two disposable macOS 26 runners](https://github.com/connectwithprakash/diskard/actions/runs/52058115095) compared 0472b71 and 7e95669 with about 1.08 million files each. The baseline-first job initially expired in the capacity queue and passed after retry.

| Order | Build 22 initial / refresh (s) | Build 23 initial / refresh (s) |
| --- | --- | --- |
| 23 first | 114.4 / 120.1 | 140.4 / 115.8 |
| 22 first | 83.5 / 68.6 | 85.6 / 100.1 |

Peak refresh memory on build 23 was 440 and 443 MiB versus 441 and 446 MiB. Build 23 main-thread gaps peaked at 44 ms. The initial 264 ms task gap on the first runner had a 13 ms main age. The refresh difference changed direction. Both builds reported 91 skipped locations. The harness leaves All files off and the scanner itself is unchanged. Keep performance open. Repeat matched order pairs on stable hardware with wall, kernel and main-thread time before drawing a regression conclusion.

Hold RC1 pending independent build 23 evidence, physical VoiceOver and pointer checks, disconnected clean and upgrade launch on macOS 14, genuine cloud eviction, energy and traffic observation, approved StoreKit sandbox and public privacy URL.

## Build 23 refresh investigation

[Same-host repeats](https://github.com/connectwithprakash/diskard/actions/runs/52092686731) ran each pair forwards and backwards on two fresh macOS 26 runners, with the starting version swapped. Values below are refresh wall seconds in execution order. Each process also completed an initial scan. The startup disk changed slightly between runs. Each contained approximately 1.08 million files and 91 skipped locations.

| Runner | First | Second | Third | Fourth |
| --- | --- | --- | --- | --- |
| A | 23 · 91.23 | 22 · 93.18 | 22 · 82.57 | 23 · 85.31 |
| B | 22 · 90.32 | 23 · 94.40 | 23 · 96.51 | 22 · 102.52 |

Across four adjacent pairs the build 23 differences were −1.94, +2.74, +4.08 and −6.00 seconds. The same build 22 binary varied by 10.60 seconds consecutively. Mean wall time was 91.86 seconds for 23 and 92.14 for 22. Medians were 92.82 and 91.75. Mean user plus kernel CPU time was 56.77 and 55.22 seconds respectively. Mean peak memory was 446 and 447 MiB. The highest refresh main-thread sampling interval was 87 ms on 23, versus 29 ms on 22.

The original 31.54 second slowdown did not recur. The previous slow refresh accumulated extra time throughout traversal, starting before 250k visits. Source comparison shows unchanged inventory traversal and the benchmark does not request flat file ranking. Variation within a binary and changing signs across pairs support an environmental component. Two machines cannot establish equivalence or isolate scheduling from filesystem latency. Track the 87 ms interval separately. Do not adjust scan logic or discard the original outlier on this evidence.

To repeat on disposable runners only, set DISKARD_REPEAT_PAIR=1 in the volume workflow with a 55 minute job timeout and a pinned baseline. Keep both matrix orders. The normal harness still runs a single pair.

## Build 23 independent review and subsequent source changes

All 12 role reports matched the lead's manifest. The independent Demo review rated Q01c, Q03b, Q03c, Q04a and Q12a as passes. Keep all 31 other checks unrated. No confirmed P0 or P1 in that session. The largest-file task found the correct 42.5 MB PDF via All files with accessibility help. The reviewer completed 62 adjacent chart transitions and ten immediate search edits. These checks do not establish VoiceOver speech or real-file safety.

- RC10 reproduced with the original Views.swift on the local Mac and [macOS 26](https://github.com/connectwithprakash/diskard/actions/runs/52095327088/job/161089100169). The initial fix passed direct shortcuts but lost Command-6 on immediate edit 11 in both environments. Scope the key-window guard to direct changes. Keep the existing same-window, no-sheet Overview transition. The revised code passed local network-denied window checks including 13 immediate edits, plus two fresh Demo processes with rapid changes and modal containment.
- RC11 passed eight local Settings round trips, four after native menu tracking with timed cancellation. The physical Escape sequence and foreground assistive control remain open. [Intel control](https://github.com/connectwithprakash/diskard/actions/runs/52097113613) stopped at the Metal renderer. No score.
- RC12 clarified recording guidance and distinguished this period from all stored locations. Retest visible text at compact sizes with retained totals.
- [Isolated macOS 26 interaction and migration](https://github.com/connectwithprakash/diskard/actions/runs/52095327072) compared build 22 source to the first follow-up revision. Median launch on 200 files was 0.817 versus 0.706 s and scan 0.144 versus 0.141 s. Also completed repeated 100k fixtures and separate-process Demo migration. The calibrated observer found zero internet sockets in 14 post-ready samples. Short-lived or earlier connections remain possible. Process energy unavailable. Repeat on the actual signed candidate.

Hold RC1. Remaining gates include physical keyboard and VoiceOver, compact visual checks, disconnected first launch and upgrade on macOS 14 arm64, genuine provider eviction, network and energy evidence, storefront testing and privacy URL verification. Keep independent scores and the signed build 23 archive unchanged.

[Final macOS 26 scene job](https://github.com/connectwithprakash/diskard/actions/runs/52098657609/job/161094157549) reproduced the original Command-2 failure, then passed two revised processes, Settings round trips and the network-denied suite including immediate edit 13. The overall workflow stayed red because macOS 15 timed out before acquiring a runner on both attempts.
