# Diskard 1.0.0 build 28 | Private candidate

Hold public distribution. Source 7d96c6b pairs the Mac app and bridge with the Rust 1.0.0 proposal bce1421. Subsequent test and documentation changes are outside the shipped app. Keep PR #6 open. Keep the testing draft unpublished.

## Artifact identity

Diskard-1.0.0-build28-macOS-arm64.zip has SHA-256 `1cbf941f912665796002f6126ebb9ec4e8035453721dd1d8ba2986ab4ac746e0`. Apple accepted submission 59b86ec3-6544-4af3-b93d-eb58dfdd1e06. Verification on a new extraction covered Developer ID, hardened runtime, secure timestamp, sandbox entitlements, arm64 architecture, staple and Gatekeeper. The authenticated draft download matched. Anonymous download returned 404. The deployment target and executable minimum are 14.0. A deployment target alone does not verify runtime compatibility.

## What ran

- [Finder recovery](https://github.com/connectwithprakash/diskard/actions/runs/52579945446) passed on macOS 15 and 26. On disposable accounts Diskard moved one generated 101 MB document. Show in Trash selected that exact item. Finder moved it back without replacing any file. Inode and digest matched and the neighboring file was unchanged. The test dismissed the receipt before quitting. This uses Finder automation, not a physical pointer drag. [Put Back was disabled](https://github.com/connectwithprakash/diskard/actions/runs/52547672372/job/162581504214) on 26. The production receipt already recommends dragging back. The support guide now matches.
- [Native source checks](https://github.com/connectwithprakash/diskard/actions/runs/52544311195) passed on macOS 15 and 26. These covered grants, sandboxed Trash, rescan, history persistence and erasure, simulated interruption, network-denied tests, compact and standard windows, Settings, keyboard navigation and local StoreKit. RC24 exercises marker and resident reader controls without an actual cloud eviction.
- [StoreKitTest on 26](https://github.com/connectwithprakash/diskard/actions/runs/52550528123) verified a missing product, simulated consumable purchase, pending state, approval and decline. The initial test helper bypassed pending. The corrected test requests deferred purchase using a dedicated fixture identifier. No real transaction took place.
- [Volume comparison](https://github.com/connectwithprakash/diskard/actions/runs/52544311058) ran sandboxed source probes against build 27 on two disposable macOS 26 hosts, reversing order and repeating each pair. All eight probes passed, with 1.082 to 1.086 million files per refresh. These probes differ from the signed application and do not measure every final reader.

| Median seconds across four runs | Build 27 | Build 28 |
| --- | ---: | ---: |
| Initial | 109.92 | 111.18 |
| Refresh | 107.91 | 102.01 |

Initial time rose 1.1% and refresh time fell 5.5%. Within-build variation exceeds these differences. No reliable speedup or regression follows from this small sample. The largest sampled main-thread gap across both versions was 48 ms.

## Signed application

[Isolated signed tests](https://github.com/connectwithprakash/diskard/actions/runs/52544625587) independently fetched the draft asset. Verification required the pinned digest, bundle identity, marketing version, build number, Developer ID team, staple and Gatekeeper. Both OS versions passed synthetic quarantine with Finder launch, persisted Demo Downloads scope from 27, the deep Unicode and hard-link fixture, and a 100,000-file scan with three marker refreshes. The signed mixed-file test confirmed 16 bytes in three files, then 17 in four, without changing original identities.

| macOS | First scan s | Refresh s | Peak sampled RSS bytes | Process socket samples |
| --- | ---: | --- | ---: | ---: |
| 15 | 2.61 | 1.46, 0.98, 1.35 | 109707264 | 64 |
| 26 | 2.56 | 1.09, 1.10, 1.97 | 133988352 | 57 |

Times include accessibility polling. No Internet socket was observed in those 121 PID samples. Brief connections and provider activity can escape sampling. Energy was unavailable. The public support document at https://github.com/connectwithprakash/diskard/blob/main/docs/mac-support.md returned HTTP 200. The candidate updates the older published wording.

## Outstanding evidence

- VoiceOver's last-phrase Apple event timed out on both hosts. A green probe job does not verify spoken output. Repeat on a prepared disposable Mac with speech observation and physical keyboard traversal through selection, review, error and recovery.
- Verify offline clean install and upgrade on disconnected hardware, including Apple Silicon macOS 14. GitHub retired the 14 image (https://github.com/actions/runner-images/issues/13518). Neither a deployment target nor process-level network denial qualifies.
- Use a disposable provider account with verified eviction, before/after residency and traffic observations. Exercise real nested grant expiry and revocation. Do not use personal cloud data.
- Exercise real sandbox product lookup, cancellation, pending updates, approval and replay with an authorized sandbox tester. Retain the simulation as a regression check. No purchase authorization is implied.
- Finish independent visual inspection, pointer and keyboard testing, sustained energy and traffic observation. Do not copy build 27 scores onto this candidate.

Both signed hosts retained a read-only grant across the upgrade from 27. Adding a third file while the app was closed served as a freshness check. This single-grant result cannot establish behavior for overlapping or expired grants.

## Disposition

All 14 signed jobs completed on attempt eight, after retries of jobs canceled with zero steps. The two speech jobs completed with warnings. The separate cleanup flow restored the selected file via a filesystem move on both hosts. The Finder-specific test above provides the stronger user-facing check. The [build 28 matrix](build28-matrix.csv) distinguishes required gates from independent reviewer scores. Hold publication while release-critical checks remain open.
