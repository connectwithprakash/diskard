# Private RC1 candidate evaluation | 0.9.0 (24)

Hold promotion. Use only the Apple Silicon archive from source 301c69e with the following SHA-256. Earlier local iterations with the same version were superseded before handoff.

```
ece7a7f4cc530003feff0b21f67979b70a84f55f324ba58551cf5a549ecef2ae  Diskard-0.9.0-build24-macOS-arm64.zip
```

## Evidence

- The staged archive matched the digest. Developer ID, secure timestamp, hardened runtime, sandbox entitlement equality, minimum deployment target 14.0, notarization, stapling and Gatekeeper assessment passed. This is a direct download build.
- The extracted app launched locally with --demo. The observer initially counted no on-screen window. An explicit activation showed one. A known loopback listener calibrated lsof. Three launches yielded 40 samples each with no open Internet sockets on the app PID. Approximate process energy deltas were 0.637, 0.639 and 0.629 J over startup and idle sampling. These are local process counters. They exclude system services and do not measure full scan cost, traffic between samples or physical battery drain.
- The unchanged Rust workspace passed 59 tests. Native synthetic checks and network-denied window tests passed locally, including 13 immediate edits and keyboard and pointer selection of 2, 12 and 20 chart points. The compact dark History capture now shows the complete last date. The light standard chart preserves the measurement gap. Applications captures wait for both bundles. Offscreen snapshots omit sidebar content, so use a foreground session to judge it.
- [Recovery on macOS 15 and 26](https://github.com/connectwithprakash/diskard/actions/runs/52110716514) passed with disposable grants, selective movement, twin preservation, restored identity and rescan. This used 0237d2d before the chart padding literal was extracted into a shared constant. Recovery code did not change. [StoreKit simulation](https://github.com/connectwithprakash/diskard/actions/runs/52110329501) passed on macOS 15 using the separate test host.
- [First window matrix](https://github.com/connectwithprakash/diskard/actions/runs/52110716618) reproduced the same stale test coordinate on both systems. Clicks were calculated with a 12 point inset after the plot changed to 28. The fixture now shares the inset and computes click positions independently from timestamps. Both Apple Events to VoiceOver timed out. Accessibility trust alone does not establish speech.
- [Public support and privacy](https://github.com/connectwithprakash/diskard/blob/1fa240e263dce5c98d3fb1ee43d430964b7d3b26/docs/mac-support.md#what-stays-on-your-mac) was accessible without authentication. The raw file matched the local document. The default branch path returned 404. Use the verified permalink until a maintained URL is live.

## Remaining independent checks

Follow the [controlled handoff](rc1-verification.md#controlled-handoff) with this digest and disposable profiles. Include a build 23 upgrade. Verify the actual archive via a quarantined Finder launch, disconnected clean start and upgrade on macOS 14 arm64, foreground visibility without helper activation, physical Escape and keyboard focus, VoiceOver speech, display preferences, genuine provider eviction, full-scan energy and network observation and StoreKit sandbox on the store build. Never buy a real tip or bypass Gatekeeper. Leave blocked checks unrated. Do not promote this candidate on source-level evidence alone.

## Final source matrix

[macOS 15](https://github.com/connectwithprakash/diskard/actions/runs/52111700449/job/161135983752) passed the corrected scene matrix, including both processes, chart selections and 13 immediate edits. The VoiceOver probe produced no verified utterance. The first four macOS 26 attempts timed out waiting for a runner. See the fifth attempt below.

## Independent review and follow-up

The [fifth attempt on macOS 26](https://github.com/connectwithprakash/diskard/actions/runs/52111700449/job/161215613516) completed the original source matrix after four runner timeouts. Two fresh processes, the network-denied window checks, 20 pointer targets and 13 immediate edits passed. No verified VoiceOver utterance.

The resumed Demo review on macOS 27.3 supersedes the interrupted summary. All 12 roles reported. Q01c, Q03b, Q03c, Q04a, Q08b and Q12a passed. Thirty remain unrated. Three supplemental P2 issues require independent retesting on a later artifact. Keep the build 24 ZIP pinned.

- PD01. Seven unmeasured hours between clusters appeared continuous. RC14 now breaks the line and fill between bursts and retains the explanation when pinned. The six-hour threshold is a display heuristic. Regular daily samples remain connected.
- PD02. The penultimate scan was within one pixel of another scan. Choose scan pins an exact timestamp. Verify using a pointer with 46 records and confirm unchanged comparison dates.
- PWR01 and M2. Repeated Command-F should select the current query. Test Studio followed by Sketch without Command-A. Repeat physically.
- M1. Record which menu exposes Close on each OS. Check the active window after physical Escape before sending Command-W.

[Follow-up validation](https://github.com/connectwithprakash/diskard/actions/runs/52136878427) passed on 15 and 26. Four fresh launches verified Find selection and replacement. Both network-denied suites covered burst segmentation and exact pin state. A local foreground attempt stopped before the scenario when the app lost focus. Subsequent local native and network-denied suites passed with additional burst captures and RC16 fractional tick suppression. Compact light and dark inspector captures show both actions and the two-item tray. They cannot establish actual keyboard focus or speech. The other controlled gates above remain open.
