# RC1 preparation after Beta 13

**Hold designation.** Build 20 is the public reference. Build 21 is a separate development candidate. Never use a build 20 ZIP as evidence for build 21.

## Independent review of build 20

Run B668571C-6CB9-41CA-90BE-94C915FF9BE5 in the Obsidian reports folder contained the Quality Lead consolidation and 12 matching reports. Reviewers shared one serialized Demo session. The formal results were six passes (Q01c, Q03b, Q03c, Q04a, Q08c, Q12a), no rated failures and 30 open checks. No weighted score. No confirmed P0 or P1 in Demo.

History keyboard matched the buttons in 62 comparisons with no endpoint wrap. Large files Hide and Unhide, category alignment and explanation of the locked copy passed. Keep those checks in future rounds. Search passed the prescribed ten attempts but a separate rapid transition failed once in two attempts.

## Additional evidence outside the scorecard

- Q09a and Q09b. [macOS 26 comparison](https://github.com/connectwithprakash/diskard/actions/runs/51128409130) ran four launches per version with 200 files. Build 20 median/worst readiness was 409/493 ms versus 488/1428 ms on build 19. Initial small scan was 81/86 ms versus 87/209 ms. In four 100,000-file cases per version the results scrolled during work. Stop retained the previous timestamp and stale status. Build 20 median/worst Stop was 69/76 ms versus 73/80 ms. These are instrumented app timings including settling. Q09c still needs matched energy measurements.
- Q12a. The review copy lacked quarantine. The separate [Safari run](https://github.com/connectwithprakash/diskard/actions/runs/51146394282) verified the original archive, quarantine and Finder welcome screen. This covers online first open only.
- Q06a. In a separate sandboxed Demo fixture built from build 20 source with no persisted user defaults, four foreground Command-comma and Command-W round trips returned to the main window and accepted Command-6. The reported automation timeouts remain unconfirmed. Do not treat a background launch as a valid test.
- RC04 and Q11c. A network-denied fixture tested 34 measured targets with varying totals, a time gap, endpoint hits and adjacent selections. It hit-tested the surface, delivered down and up, then checked selected date and both comparison IDs. It also checked inclusive time boundaries and reversed growth separately. Physical pointer input and visible labels still require independent inspection.
- DK-001, DK-006, DK-007 and UX01. Synthetic equal-size action names, 12 viewport cases, accessible receipt row counts and 0/1/2 entry wording provide partial evidence. Physical speech, second scale, end-of-list fit and observable intermediate counts remain open.

## Build 21 changes and retest

RC03 reproduced on the build 20 source with the main window key. On the same event turn as selecting Overview, Command-6 was unavailable and x edited the outgoing field. Three of three stayed on Overview. Waiting 10 ms masked it. A temporary shortcut handler on the outgoing detail now uses the active window and selection. Repeat with a selected range on Documents page two, both immediately and after settling. Require Documents, Fix notes and no wrong-field edit.

For Q07a cancel a two-item Review and use Space without moving focus. Verify the initiating button reopens Review and both items remain untouched. Repeat from the protected duplicate inspector. Check the focus ring and speech separately on prepared profiles. Never trigger Move during this check.

## Before sign-off

Repeat the [controlled handoff](rc1-verification.md#controlled-handoff) on the actual candidate. Prioritize a clean macOS 14 offline first open, physical keyboard and VoiceOver, accessibility display preferences and two scales, real provider eviction, file identity and real Trash recovery with disposable fixtures, network observation, installation and migration, support and privacy links, and the approved test storefront. No personal files or real purchases.

## Candidate evidence

The [initial isolated run](https://github.com/connectwithprakash/diskard/actions/runs/51185285502) passed Settings, capture dimensions, dense pointers and rapid navigation, but Space after cancellation did not reopen Review. SwiftUI focus state alone did not prove the button could receive Space.

The [corrected macOS 26 run](https://github.com/connectwithprakash/diskard/actions/runs/51194255329) at 4e6d5c8 passed. A separate sandboxed Demo bundle, with no saved defaults and no global input hooks, used the production scene and exercised the following.

- Four Settings opens with Command-comma and dismissals with Command-W returned to the key main window. A following Command-6 opened Documents each time. This does not diagnose the other Mac's accessibility connection.
- The fixture clicked the tray button, issued two Tabs and Escape, asserted the exact original AppKit first responder and then used Space to reopen Review. Both cancellations retained the same two IDs and an empty simulated Trash. This does not rate Tab order, the visible ring or spoken labels.
- A separate network-denied test executable completed all 12 size, scope and appearance cases. All 34 History targets persisted, both comparison IDs stayed fixed, and the three new same-turn key equivalents passed after ten settled input checks. The local rerun also passed. Clippy, formatting, 58 Rust workspace tests, 35 no-default-feature checks, terminal smoke and 11 browser tests passed during preparation.

Reproduce on an isolated unlocked Mac with `bash apps/macos/build.sh --scene-test` followed by `bash apps/macos/build.sh --offline-test`. Run sequentially. The foreground test controls its own Demo window only. Reject inactive windows and a missing completion marker. Keep production and fixture builds distinct.

The local build 21 preview compiled without the foreground test flag and passed deployment target, path and ZIP checksum checks. The preview uses an ad hoc signature. Do not distribute it to reviewers or treat it as a notarized release.
