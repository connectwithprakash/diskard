# Diskard 0.9.0 (25) | Private RC1 candidate

Hold public promotion. The private review archive comes from db8fcf4 and includes the build 24 follow-up fixes in 1ef45d9. No public release or tag. Verify the receiving copy before testing.

```
ffc8a54ecc7621457a21f37b56b51054147f7bb82f829b7d4a5cc2d357f80e1b  Diskard-0.9.0-build25-macOS-arm64.zip
```

## Candidate and handoff

- Developer ID, timestamp, hardened runtime, expected sandbox entitlements, notarization, stapling and Gatekeeper assessment passed. The staged copy matched the digest. The arm64 binary declares macOS 14.0. Minimum deployment metadata cannot establish runtime compatibility.
- The local welcome window was active at 0.5 and 1 second, and absent from the on-screen list at 3, 5 and 10 seconds. Record initial visibility before interacting or attaching a controller. Local signed Demo startup and idle sampling saw zero open Internet sockets in 40 samples after a positive loopback control. The observed process energy delta was approximately 0.626 J. This is not a full scan or system power measurement.
- Use Diskard Build 25 Coordinator in the bodhi vault. The archive and 12 assignments were checked locally. Require a new UUID and separate reports. Prioritize visible gaps, exact timestamp selection, repeated Find, flat-chart labels and independent launch. Preserve existing history. Unknowns stay unrated.

## Controlled verification

59 Rust workspace tests and the native packaging suite passed. The hosted validation snapshot at 3d29082 matches the app and test source apart from public release metadata. Hosted test apps are separate from the private notarized archive.

[Full-volume observation](https://github.com/connectwithprakash/diskard/actions/runs/52139319681) used a disposable macOS 26 host and a test-only observer at 736bbad. Initial and refresh each counted 1,082,324 files with 91 skipped locations. Stop took 6 ms. Initial elapsed time was 98.34 s, refresh 85.00 s. Peak memory was 257 and 448 MiB respectively. Maximum main-queue sampling interval was 24 ms in both phases. This single instrumented pair cannot establish a speedup. The calibrated observer saw zero open Internet sockets in 316 samples of the test process. Brief connections and other processes are outside that evidence. Both energy counters were unavailable.

[Welcome launch](https://github.com/connectwithprakash/diskard/actions/runs/52139796109) passed on macOS 15 and 26 with fresh source builds. Every half-second sample from 3 through 10 seconds showed a launched, active app with a visible window and no helper reactivation. The local loss of visibility did not reproduce there. Check the exact signed ZIP independently.

[Sandbox and recovery](https://github.com/connectwithprakash/diskard/actions/runs/52139196899) passed on 15 and 26. The fixtures exercised nested grants, selective moves, duplicate confirmation, substitution, twin preservation, restored identity and refresh. [StoreKit simulation](https://github.com/connectwithprakash/diskard/actions/runs/52139196905) passed one hosted consumable test on 15. No real purchase was made.

[Scene verification](https://github.com/connectwithprakash/diskard/actions/runs/52139196975) passed on 15 and 26 after runner capacity retries. Each completed two fresh processes, repeated Find, Settings, 13 immediate edits, burst segmentation and exact pin selection. Both VoiceOver probes warned that speech was unverified. Do not award speech credit.

## Promotion gates

Use the [controlled handoff](rc1-verification.md#controlled-handoff) against this checksum. Keep independent Demo reports separate. Verify quarantined Finder launch, disconnected clean install and upgrade from 24 on macOS 14 Apple Silicon, physical focus and VoiceOver in a prepared profile, genuine provider eviction, signed full-scan traffic and energy on an isolated host and product availability in an authorized store sandbox. Never override Gatekeeper. Preserve the original archive and prior scorecards.
