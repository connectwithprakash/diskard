# Beta 7 local verification · 0.9.0 (14)

Scope is the native design system and two findings from the independent Beta 6 Demo run starting 20261220-003801 NPT. Source reports remain in the bodhi vault. See [contracts](design.md#native-contracts-from-beta-7) and [acceptance criteria](backlog.md).

| Evidence | Decision |
| --- | --- |
| DK-002 · P2 | Reproduced full replacement before the change. Three consecutive immediate field-editor insertions now produce Fix notes. Delayed selection and caret tests also verify page and scroll. Repeat with physical Command+6 and immediate typing on an independent Mac. |
| UX01 · P3 | English zero, singular and plural progress assertions pass. Verify other locales when translations ship. |
| DK-006 | Captured Overview and Documents inspector for both sample scopes at three content sizes in both appearances with two selections. Spot checks show accessible placement of sample buttons and tray. Full keyboard traversal and composited window contrast remain open. |
| DK-001 and DK-007 | Equal-size same-name spoken disambiguation and VoiceOver traversal of success and partial receipts remain open. |
| DK-003/004/005/008/009/010 | Preserve independent Demo disposition. Native fixture suite passes. No live safety claim. |

Run the design guide command with a window server and cargo test --workspace --locked --offline. Local evidence in target/mac includes b7-red.log, b7-final.log, b7-rust.log, Window and Inspector PNGs and the isolated Sidebar pair. The build script overwrites captures. Archive separately before comparing builds. The local app has a development signature. No public release, notarization or live cleanup is part of this check.

## Candidate audit

An AppKit child traversal found a sample-location sheet left open by an earlier fixture. Clear that state and reject any attached sheet over the inspector. Inspect the native field and menu records alongside the window captures. Receipt outcomes explicitly carry a static text role. The extension field has a persistent accessible name. Rescan uses a secondary bordered style so it remains legible in both appearances and does not compete with Review. Keep the primary treatment at onboarding.

This host has VoiceOver off and no external accessibility or screen capture grant. In-process inspection, programmatic editor input and isolated sidebar renders cannot establish spoken navigation, the full physical Tab sequence or all composited materials. Retain those checks in the independent queue. Build 14 is reviewed as a prerelease only.
