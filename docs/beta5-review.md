# Beta 5 · Build 12 local candidate

The build 11 Demo review rated 9 of 36 checks. It used one Mac and twelve perspectives. Retain the other 27 as open until verified. Do not carry scores forward.

| Finding | Build 12 change | Evidence and remaining check |
| --- | --- | --- |
| DK-001 · P2 | Include, Hide, Restore, details, Remove and receipt actions share name, size and location. | Equal-size duplicate fixtures pass. Confirm VoiceOver speech, long paths and keyboard traversal. |
| DK-002 · P2 | Category sessions remember the last input or row separately from selection. Re-entry restores a valid target or search. | Native field editor retained Field notes on page two sorted by Name. Repeat via physical keyboard and verify scroll at two scales. |
| DK-003 · P3 | Empty scans omit suggestions. Empty demo offers a sample scan. Hidden suggestions remain reachable. | Empty, populated, exclusion and recovery tests pass. Compare zero search results manually. |
| DK-004 · P3 | Tray and review describe bytes to move. Demo clarifies zero reclaimed space. | Test covers proposed bytes. Confirm wording through a full assistive review. |
| DK-005 · P3 | Failed simulations direct users to Review remaining after refresh. Live errors remain separate. | Simulated partial failure, retry, cancellation and restore pass. Real recovery requires isolated validation. |

Overview puts the chart and largest category before suggestions. Retest suggestion discovery and last-row visibility. Exact bytes disambiguate rounded history totals and category endpoints. No new live file privileges.

## Evidence

Run DISKARD_WINDOW_QA=1 bash apps/macos/build.sh --preview on a graphical Mac for the optional window test. This creates an ad hoc preview. The separate local Developer ID signed ZIP has SHA-256 ed56db5bb10169b4f2c189fcb6b72b74079e5f27fbca4bb879cece879f4759b2. Strict signature, arm64, minimum macOS 14, build 12 and ten icon variants verified. No notarization or publication. Recompute the digest after stapling.

Local tests passed for 55 workspace cases, 35 no-default-feature cases, CLI smoke, seven web flows, native fixture tests and signed sandbox checks. AppKit renders at 760 × 520 and 940 × 640 in light and dark showed the breakdown and tray. Offscreen materials and sidebar were incomplete. No full Q01a or Q11b score. Real Trash, accessibility settings, performance, migration, signing acceptance on another Mac and physical interaction remain open. Keep v1.0 on hold.

## Published Beta 5

[Build 12](https://github.com/connectwithprakash/diskard/releases/tag/mac-v0.9.0-beta.5) at 9339587 was accepted by Apple, stapled and repackaged. Use SHA-256 `5a799c22467f6fa8841838f7056136e167d3dcc11464087d6c5d69348f2d2420` for the public archive. The earlier digest applies only to the unstapled candidate.

[Independent Demo Mode launch](https://github.com/connectwithprakash/diskard/actions/runs/50521034400) and [Safari download and Finder first open](https://github.com/connectwithprakash/diskard/actions/runs/50521037266) passed. Safari retained quarantine on the ZIP and the extracted app. With assessments enabled on macOS 26.7.3, ordinary Open consent led to both welcome actions. The five product retests remain separate.
