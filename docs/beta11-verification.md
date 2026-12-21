# Beta 11 prerelease

Build 18 targets B18A to B18C. The build 17 Demo review covered 12 roles. Seven of 36 checks were rated, with six passes and one failure. Keep the other 29 open. No live safety or performance conclusions follow from the Demo.

| Finding | Disposition and independent check |
| --- | --- |
| DK-002, P2 | Two of five misses followed by five successes. The old code explicitly yielded before setting focus. Request input on appearance and restore the saved range through the existing field editor notification. Window key events test replacement at first observed focus. Physical input before focus is still open. |
| Discovery accessibility, provisional P2 | The original List grouped actions with the row. Use separate bordered buttons, file-specific names and identifiers, and focus Show hidden when the row disappears. Retest Tab, Space, persistence and VoiceOver on the actual sheet. |
| Duplicate review, P3 | Risk text ignored the retained copy. Prioritize the keeper when present and preserve the full path and revalidation. |
| Applications, P3 | Overview held file totals, detail held bundle totals. Give bytes in Overview and keep the actual count in detail. Never interpret leaves as bundles. |
| Copy, P3 | Cover singular and plural exclusions, exactly 100 MB and strictly older than 90 days. Remove the sidebar Settings ellipsis. |
| Trends | Compare the selected endpoints above a chart of individual changes since the first complete scan in the period. Keep gaps, exact endpoints, scope matching and current-scan inspection. No inferred rates or recovered-space claims. |

Run the offline suite from [RC1 verification](rc1-verification.md). Inspect Trends, Apps, Inspector and Window captures at all three sizes and appearances. LargeVisible and LargeHidden exercise the discovery sheet layout. Require foreground verification for window material, focus and speech. RC1 remains on hold.

Local evidence on macOS 26.6.2: 58 Rust tests, strict lint, 11 browser tests and network-denied native suite passed. All 12 window combinations completed, five editor-ready key events replaced the range, and focused Space toggled the identified movie twice with the plan intact. Tests directly assign the button first responder. Independent Tab traversal, physical immediate typing, speech, genuine provider eviction, clean disconnected launch and macOS 14 runtime remain open. No new live or hosted destructive tests were run.

## Public verification

[Beta 11 build 18](https://github.com/connectwithprakash/diskard/releases/tag/mac-v0.9.0-beta.11) at e2826f4 uses the original notarized archive. Draft and public downloads matched the pinned ZIP and checksum byte for byte. Validation commit 58692f9 passed [hosted Demo launch](https://github.com/connectwithprakash/diskard/actions/runs/50905194374) and [Safari download and Finder first open](https://github.com/connectwithprakash/diskard/actions/runs/50905198938). The first Safari attempt ran zero steps due to hosted capacity. The retry passed. Seven active reviewer notes were updated and read back. Independent review ratings remain open.
