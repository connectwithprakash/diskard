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
