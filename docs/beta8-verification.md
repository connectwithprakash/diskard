# Beta 8 · 0.9.0 build 15

The independent build 14 Demo review left 29 checks unrated. This ledger reports engineering evidence for those checks. It does not transfer scores across builds. Preserve the original scorecards. Reviewers should start a fresh run for the eventual distributed artifact.

## Regression decisions

- DK-007 / PRV01. Two adjacent text outcomes appeared as one in the independent snapshot. Build 15 renders a native list with stable file identity, distinct outcome identifiers and separate live recovery buttons. On the local window server, two successes yielded two AXRow elements, a failure plus a success yielded two, and retry yielded one. The model checks one path and size per label. Repeat with VoiceOver to establish the actual spoken order, item independence and navigation to Show in Trash.
- Recovery copy now names Demo Mode and explains how to reach it via the sidebar. In the mixed receipt only the failed item was available for retry. Demo simulated moves never measure real recovery.
- DK-002 immediate typing passed three native editor trials. Keep independent keyboard retests. UX01 has deterministic count tests for zero, one and two. Spoken progress still needs observation.

## Evidence from native windows and fixtures

Run DISKARD_WINDOW_QA=1 bash apps/macos/build.sh --test on a test Mac. Inspect Window and Inspector images for both scopes and appearances, plus Receipt-2-2, Receipt-2-1, Receipt-1-1, StoppedRefresh and UnicodeCompact in target/mac. An attached sheet fails the inspector check. A bitmap may omit sidebar materials. Do not use isolated renders to certify composed contrast.

| Check | Evidence or remaining step |
| --- | --- |
| Q01a | Verified title, actions, totals and populated tray in 760 × 520 and 940 × 640 captures in both appearances for Sample Mac and Downloads. The intermediate 850 × 572 size was also exercised. |
| Q02a/b/c | Partial. Chart hit targets, editor restoration and cancellation have assertions. Complete the component audit including one activation per key, hover and focus after modal dismissal. |
| Q03a | Open. Obtain an unaided five-second first impression from someone unfamiliar with the flow. |
| Q04b | Verified stopped refresh retains prior timestamp, stale state and history count. Planning disabled until rescan. Subsequent scan succeeds. |
| Q04c | Partial. Invalid saved grant, denied sibling, re-add and rescan tested separately. Repeat with a truly expired grant and inaccessible child together. |
| Q05a/b | See performance evidence. Check visual progress, focus, continuous scrolling and row expansion under load. |
| Q05c | Open. Repeat navigation on a prepared Reduce Motion account. |
| Q06a | Partial. Test Settings, refresh, Escape, Back and disabled commands from the keyboard in the delivered bundle. |
| Q06b | Partial. Changed identity blocks preview and substituted links are refused. Confirm Finder and Quick Look targeting for both namesakes. |
| Q06c | Verified using the signed cross-process sandbox fixture. Saved scope, dark appearance, exclusions and summary persisted. Removing locations invalidated the saved summary. |
| Q07a/b/c | Open. Physical focus traversal, VoiceOver, enlarged text, contrast measurement and transparency settings require an appropriately configured environment. |
| Q08a | Partial. Error copy reviewed visually. Perform the read-aloud task against actual denial and expiry states. |
| Q08b | Verified zero, one and two selections, 850 MB and 2.85 GB estimates, matching review totals, failure and retry accounting, and signed history labels. |
| Q09a/b/c | See performance evidence. Report CPU separately from energy and process timing separately from user feedback. |
| Q10a | Verified by complementary fixtures. Two equal-sized namesakes and one hard-linked source across nested roots counted three files and 16 logical bytes. Protected source excluded. Hosted volume probes check skipped paths. |
| Q10b | Core live recovery verified on disposable Macs. Full safety sign-off requires Finder collision handling, independently reconciled receipts and interruption across relaunch. |
| Q10c | Partial. No network entitlement. History opt-in, compatible scope, persistence and erasure verified. Require offline network observation for the app process. |
| Q11a | Verified two long names with accents, emoji and different suffixes at depth, distinct accessible identities, and full path in the compact inspector. |
| Q11b | Partial. Need first and last rows and focus at a second physical display scale. |
| Q11c | Verified signed 1,000,000-byte changes, chronological endpoints, one-scan baseline, gaps, scope isolation and inclusive 7/30/90-day windows. |
| Q12b/c | Open. Check branding, clean install, migration, links and support on the signed distributable. |

## Isolated live recovery

[Build 15 recovery and sandbox jobs](https://github.com/connectwithprakash/diskard/actions/runs/50690444067) passed on macOS 26 and macOS 15 Intel. Test-only signed bundles used dedicated disposable grants and generated files. No personal files or system Trash purge. Both jobs exercised cancelled review, duplicate submission, a swapped symlink, partial results, rescan, byte comparison after restoration, cache recovery, Stop, parent rename, source locks and Xcode identity restoration. Reopening a saved read-only grant denied writes. Demo ignored live bookmarks. These runs establish behavior for the generated fixtures only.

## Performance evidence

[Full-volume comparison](https://github.com/connectwithprakash/diskard/actions/runs/50690444058) ran the same sandboxed harness across both checkouts on each of two macOS 26 runners. The old log labels 0.9.0 and 0.8.0 mean candidate ecf7845 and baseline 08004be respectively. Both revisions actually use product version 0.9.0. The driver now uses role labels.

| VM and order | Build | Initial seconds | Refresh seconds | Peak MiB after refresh | Max main timer gap ms |
| --- | --- | ---: | ---: | ---: | ---: |
| A, first | 15 | 109.64 | 80.34 | 446 | 29 |
| A, second | 14 | 90.40 | 95.41 | 445 | 29 |
| B, first | 14 | 87.67 | 80.88 | 448 | 27 |
| B, second | 15 | 67.87 | 69.57 | 443 | 27 |

Each initial scan counted more than 1.08 million files. Eight category totals reconciled and all four runs reported 91 skipped locations. Access to Users was incomplete, with the recovery hint shown. Initial time changed direction with run order. The first 250,000 entries on A took 37.26 seconds on build 15. Build 15 refreshed faster in both pairs, but two VM pairs cannot establish a general speedup. Stop to worker completion was 6 ms on both build 15 volume probes. The main timer is a scheduling proxy, not a frame rate.

[First controlled interaction run](https://github.com/connectwithprakash/diskard/actions/runs/50690914280) used three independent launches per build on a matched 200-file fixture. Build 15 median/worst launch 545/685 ms versus 645/1657 ms on build 14. Small-scan median/worst 81/108 ms versus 121/179 ms. The first large fixture measured 1.236 seconds on build 15 followed by 0.857 on build 14. Investigate that order-sensitive comparison with alternating paired repeats before inferring a regression.

[Balanced comparison and extended fixtures](https://github.com/connectwithprakash/diskard/actions/runs/50691329327) used the same macOS 26 VM and reversed the first build on alternate pairs. Four launches and four 200-file scans per build, then four 100,000-file runs per build. Each large run included a stopped refresh and three completed refreshes.

| Metric | Build 14 median / worst | Build 15 median / worst |
| --- | ---: | ---: |
| Launch to visible test window, ms | 675 / 1755 | 625 / 931 |
| 200-file scan to settled layout, ms | 130 / 331 | 116 / 161 |
| 100k initial, ms | 664 / 1244 | 693 / 929 |
| 100k refresh, ms | 547 / 934 | 558 / 701 |
| Stop through window update, ms | 118 / 129 | 118 / 144 |
| Process CPU through final refresh, s | 3.62 / 4.20 | 3.92 / 4.08 |
| Peak RSS, MiB | 98.5 / 100 | 100 / 100 |

Q09a and Q09b meet the instrumented harness targets. The 44 percent initial difference did not persist across balanced medians (+4.4 percent initial, +2 percent refresh). Some individual samples remain variable. All eight scroll probes moved the results view while a scan was active. The test changed category, resized, returned to Overview, stopped and checked the previous timestamp and unchanged progress after 300 ms. The Stop measure includes a 30 ms settling interval and window layout. It excludes human key dispatch and independent pixel detection. Launch uses a test entry point with the real Content view and a fixture grant. It does not measure installation or onboarding. Q09c remains partial without energy measurements.

## Disposition

Seven of the previously open checks have scoped engineering verification (Q01a, Q04b, Q06c, Q08b, Q10a, Q11a, Q11c). Two more meet instrumented performance criteria (Q09a/b). Twenty remain open or partial. None are independent build 15 ratings. The live probe also confirmed an occupied restore path was preserved and original bytes restored through FileManager. Do not extrapolate that to the Finder dialog. These checks preceded the public prerelease.

## Published artifact

[Beta 8 prerelease](https://github.com/connectwithprakash/diskard/releases/tag/mac-v0.9.0-beta.8) at 1a47197 includes the Apple Silicon ZIP for macOS 14 or later. Apple accepted submission de0eba5f-e238-4582-b4ea-6be2018b0fd4. The signed archive, GitHub draft and anonymous public download matched SHA-256 `61c11614605706e26075a8a5186b3521b3f761d80fb321d59f8fbcc2fb891997`. [Hosted verification](https://github.com/connectwithprakash/diskard/actions/runs/50692441749) validated the ticket, Gatekeeper and the running executable in Demo Mode. A Safari download, Finder first open and spoken navigation remain independent reviewer tasks.
