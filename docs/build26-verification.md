# Diskard 0.9.0 build 26 | Private stabilization candidate

**Ready for independent Demo review. Hold RC1.** Source 1568276 includes the RC17 through RC21 corrections at 275e553. No new features. The private archive and checksum were staged in Diskard-Testing/Build-26 and the archive was copied to the Diskard vault. No public beta or tag.

```
6041a3186d721ce2a59325998c31dd3f5e3ff817007d40f73101ae14840f3e92  Diskard-0.9.0-build26-macOS-arm64.zip
```

Start with Diskard Build 26 Coordinator in the bodhi vault. A new UUID and digest are required. The receiving Mac must verify its own copy. The 12 assignments and active notes were checked after writing. Local sync cannot establish remote delivery. Keep the [build 25 audit](product-audit.md) and its matrix unchanged. The [build 26 matrix](build26-matrix.csv) starts without inherited scores.

## Evidence boundaries

- The local release script checked the app version and architecture, Developer ID team, timestamp, hardened runtime and exact sandbox entitlements. Apple accepted the submission. Stapling, signature and Gatekeeper assessment passed again after extracting the staged archive.
- A fresh extraction launched in Demo on the signing Mac. One on-screen window was visible at the final check. The observer detected its loopback positive control and found no open Internet sockets in 40 app samples. Process energy delta was 0.671 J. This covers launch and idle only. Brief connections, other processes and full scans are outside the observation.
- Native tests, the network-denied suite with a loopback denial control and 59 locked workspace tests passed. Compact dark burst and standard light month captures showed disconnected measurements and the timestamp alternative. Applications showed two app rows. The partial fixture used the singular skipped-location label. Native sidebar and compositor effects require live review.
- The [public support and privacy permalink](https://github.com/connectwithprakash/diskard/blob/1fa240e263dce5c98d3fb1ee43d430964b7d3b26/docs/mac-support.md#what-stays-on-your-mac) matched the local document byte for byte. The default branch raw path returned 404. Use the permalink pending a maintained public location.

## Isolated hosts

Validation snapshot 660f7b3 has the same app sources and Info.plist. It differs in test-only volume instrumentation and public release pointers. The public runners built source fixtures, never received the private ZIP and cannot attest to the installed Developer ID artifact.

- [Recovery](https://github.com/connectwithprakash/diskard/actions/runs/52225399596) passed on macOS 15 and 26. Disposable moves preserved the same-name bystander and the retained duplicate. Recovery restored file identity, including build artifacts. Stop, retry scope, parent rename, substituted links and rescans passed.
- [StoreKit simulation](https://github.com/connectwithprakash/diskard/actions/runs/52225399610) passed on macOS 15. Real product availability, cancellation, pending state and transaction handling still need an authorized store sandbox.
- [Foreground and offline UI](https://github.com/connectwithprakash/diskard/actions/runs/52225399546) passed on macOS 15 and 26 in two fresh foreground processes per host, including Settings round trips and Review. Offline pointer, shortcut and layout checks passed. Both VoiceOver probes warned that no Demo utterance was verified. No speech credit.
- [Volume](https://github.com/connectwithprakash/diskard/actions/runs/52225399520) on macOS 26 returned 1,082,326 files initially and 1,082,363 on refresh, with 91 skips each. The runner volume was mutable. Do not infer a user storage change from those 37 extra entries. The denied fixture counted one readable file and one skip. Category totals reconciled and the prior query reported 125 files while the refreshed query returned the expected 7,875 bytes. Stop took 5 ms. Wall times were 140.07 and 125.45 seconds. Peak memory was 252 and 439 MiB, maximum sampled tick intervals 47 and 71 ms. User plus kernel CPU was 76.66 and 76.14 seconds. Both energy counters were unavailable. The observer saw no Internet sockets in 450 samples. These are partial scope and resource observations.
- [Upgrade and interaction](https://github.com/connectwithprakash/diskard/actions/runs/52225399542) preserved synthetic Demo history and scope without restoring or executing the pending plan. Build 26 median / worst launch was 646 / 840 ms, 200-file scan 132 / 179 ms. All four 100,000-file trials scrolled during work. Stop median / worst was 118 / 141 ms. Peak memory reached 99 MiB. The three refresh medians were 521, 534 and 573 ms versus 595, 599 and 582 ms for build 25. Initial median was 789 versus 634 ms, a 24.5% difference. Median within-pair change was 16.3%. The worst initial run was faster on 26, 1,063 versus 1,657 ms. Investigate using reversed order before attributing a regression.
- [Reversed comparison](https://github.com/connectwithprakash/diskard/actions/runs/52227467138) on another macOS 26 host ran eight pairs and four same-binary control pairs. Initial scan medians were 578 ms on build 26 versus 615 ms on 25, with a worse outlier of 1,276 versus 859 ms. Median paired change was -5.8%. The same binary produced medians of 650 and 507 ms under different labels. Refresh medians were 514, 527 and 486 ms versus 481, 491 and 495 ms. Peak memory was 102 MiB for both. Worst candidate Stop was 131 ms. Small-scan medians were 148 versus 116 ms, above 20% in this repeat alone. Neither workload demonstrated a consistent slowdown. Keep installed measurements open and avoid a speculative scanner change.

## Remaining evidence

The [candidate matrix](build26-matrix.csv) uses the original 109 IDs and 12 required gates. At handoff no build 26 independent reports had synced. Untested story and rubric rows indicate no separate candidate verdict. Partial engineering evidence does not satisfy the gate. Run the agent-stack checker from the [audit](product-audit.md) with docs/build26-matrix.csv and candidate B26. Expected exit 1 until every required row passes.

- Independent reviewer verifies the digest and launch. Follow the focused RC17 through RC21 script in Demo. Verify speech in a prepared VoiceOver profile and physical focus independently.
- Release QA uses an authorized disposable arm64 Mac for quarantined first open, offline clean install and upgrade from 25, including macOS 14. Never change security settings. The available isolated hosts ran macOS 15 and 26.
- Controlled QA uses disposable grants and provider fixtures to test revocation, cloud eviction without hydration, installed Trash and byte recovery. Collect signed full-scan traffic with a positive control and actual energy readings. Use only an authorized store sandbox for real products. No controlled tests on a personal profile.

## Independent review and controlled follow-up

**Private review completed. Hold RC1.** The final resumed lead report supersedes the interrupted disposition. The 28 notes represent one campaign on a shared macOS 27.3 arm64 Mac. The final lead links 12 distinct roles with the pinned digest. Independent scores are Q03c 5/5, Q08c 4/5 and Q12a 5/5. Zero rated failures, 33 unrated. No confirmed P0 or P1 in Demo. The receiving Mac verified the ZIP, app files, signature, team, stapling and Gatekeeper. Finder showed an active window at 3 and 10 seconds. Neither app nor archive carried quarantine.

| Scenario | Disposition |
| --- | --- |
| RC17, RC18 | Both selection orders, actual retained paths, clearing, hiding the final matches and keyboard recovery passed in Demo. |
| RC19 | Zero and plural units and one skipped location observed. RC23 scanned one real byte in a disposable fixture. Speech and live Reveal remain open. |
| RC20 | Zero, mixed and complete outcomes passed. Earlier moves retained their own recovery action. Only failed items returned to Review. |
| RC21 | Both burst breaks and dense timestamps passed. RC23 covered consecutive hours across midnight, regular days and a skipped day. |
| RC04, RC15 | Stop kept the prior history count with recording enabled. Retry added one observation. Repeated Find passed including partial selection. |
| M01, RC11 | External automation missed Command-6 in four immediate trials after Command-W and succeeded after a fresh window snapshot in four controls. Physical delivery unresolved. |

[RC22 and RC23 on isolated Macs](https://github.com/connectwithprakash/diskard/actions/runs/52259720629) used the candidate app source with test changes only. On each of macOS 15 and 26, two processes delivered eight immediate and eight settled main-window events with and without menu tracking. All reached Documents. Four additional prebuilt events addressed to the closing window on each OS also reached Documents. This does not measure controller delivery or physical input. The local scene run lost focus before opening Settings and was excluded. RC23 passed locally and on both hosts. Neither host verified a VoiceOver utterance.

Do not forward or replay keys speculatively. Use a physical keyboard on the reporting OS with the verified candidate, confirm the Overview shortcut, then close Settings once and press Command-6 immediately. Repeat after inspecting and dismissing Window and compare with a deliberate pause. Record the first destination before retrying. Stop if focus leaves Diskard.

Only ZIP is cleared among the twelve release gates. The other eleven require the remaining evidence in the matrix. The original build remains unchanged.

## Signed build 26 follow-up, December 28

Hold RC1. The unpublished draft contains two pinned ZIPs. Build 25 is the upgrade baseline. Build 26 is the candidate. Never publish the testing draft. The scripts verify the archive checksum, bundle and build, Apple signing requirement and team, staple and Gatekeeper assessment.

| Signed test | macOS 15 arm64 | macOS 26 arm64 |
| --- | --- | --- |
| Synthetic quarantine, Finder to welcome | [Passed](https://github.com/connectwithprakash/diskard/actions/runs/52278498451/job/161672626769) | [Passed](https://github.com/connectwithprakash/diskard/actions/runs/52278498451/job/161706693145) |
| Replace 25 with 26 at the same path | [Passed](https://github.com/connectwithprakash/diskard/actions/runs/52278498451/job/161672626921) | [Passed](https://github.com/connectwithprakash/diskard/actions/runs/52278498451/job/161672626842) |
| Initial 100,000 files, seconds | 2.079 | 1.735 |
| Three refreshes, seconds | 1.298, 0.774, 0.531 | 0.886, 0.536, 0.967 |
| Sampled peak RSS, bytes | 111165440 | 132726784 |
| PID Internet socket samples, none detected | 58 | 51 |

Upgrade persisted the Demo Downloads scope without grants or simulated moves. Safari download, disconnected first launch and macOS 14 remain open. An earlier path assertion rejected a relocated app. The revised probe verifies its signature and compares the Info.plist and executable.

The combined workflow stayed red because pressing a modal folder button synchronously timed out. The [separate signed scans](https://github.com/connectwithprakash/diskard/actions/runs/52279281443) used Command-O and verified the picker before granting the fixture. Each refresh had to show a new count. Relaunch showed the saved folder. Timings include accessibility polling. Socket sampling had a positive control and can miss transient traffic. Energy readings were unavailable. This exercise covers one folder and cannot establish full-volume performance or offline operation.

## Source correction after signing

RC24 reproduced two direct readers accepting a resident-looking leaf inside a synthetic remote.ICLOUD folder. Earlier eligibility checks may have prevented exposure. No live download was observed or tested. Commit aaebffb guards duplicate hashing and Xcode evidence reads. Local ordinary and network-denied tests passed. [Isolated source tests](https://github.com/connectwithprakash/diskard/actions/runs/52277710352) passed on both OS versions including resident controls and recovery fixtures. Build 26 lacks this correction. Package a new private candidate and retest before promotion.

## Signed live upgrade and recovery

The [live upgrade](https://github.com/connectwithprakash/diskard/actions/runs/52292721862) supersedes the saved-grant gap above on 15 and 26. Build 25 scanned two generated files. With Diskard closed, the test replaced it at the same path and added a third file. Signed build 26 rescanned the saved folder without a new grant and saw three files.

The [first recovery run](https://github.com/connectwithprakash/diskard/actions/runs/52291932787) restored the selected file on 15 but left the receipt open at quit. On 26 the picker had already closed, and the driver stopped before selection. The revised probe checks the resulting scope, selected path and receipt, then dismisses the sheet. It never retries the Trash action.

[Signed recovery passed on both hosts](https://github.com/connectwithprakash/diskard/actions/runs/52299623290). After cancellation both files remained present. One generated 101 MB file moved to Trash after plan validation. The driver checked the receipt path and restored the exact item without overwriting. Device, inode and SHA-256 matched for both files. This uses a scripted restore, leaving Finder Put Back and adversarial multi-item tests open.
