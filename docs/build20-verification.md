# Build 20 verification

Beta 13 candidate for RC1 review. Source ac03d19, compared with Beta 12 build 19 at c0d477f. Published as a GitHub prerelease after private verification. The build 19 score remains seven rubric passes, 29 open and a separate RC04 failure. Do not copy those scores forward.

## Package

Diskard-0.9.0-build20-macOS-arm64.zip for Apple Silicon. SHA-256 `236f64556a6ea0410b16e3aa6c14b5fdd600ae27a36859c920a2ba9b24f3609b`. The distribution script checked the 14.0 deployment target, Developer ID, runtime, sandbox entitlements, Apple notarization, stapled ticket and Gatekeeper on the extracted ZIP. Hosted source builds do not attest the ZIP.

## Local evidence

- Workspace tests passed 58 checks and the no-default-features run passed 35. Formatting, strict Clippy, terminal smoke and 11 prototype tests passed.
- The network-denied native executable reached the final recovery marker. Its window fixture checked Sample Mac and Downloads at 760 × 520, 850 × 572 and 940 × 640 in light and dark appearances. Captures show aligned Overview tracks in the standard window. The native sidebar material is absent in cached window bitmaps. Check it live.
- RC04. The previous implementation failed a second Right event in the corrected two-scan fixture. The candidate passed traversal in both directions at 2, 12 and 20 scans, including endpoints, a gap and unchanged comparison IDs. Both pointer endpoints persisted. Check physical Option arrows and rapid repeats separately.
- RC03 accepted ten immediate replacement edits. Receipt navigation yielded 2, 2 and 1 accessible rows. Generated events exercised Option-Down, Option-Up, Hide, Show hidden and Unhide in one window with the same plan. Native Tab entry and actual VoiceOver speech remain separate.
- Retained duplicate selection blocked the matching copy, explained why and restored eligibility on Clear. Independently activate Review plan from that inspector. Verify narrow sizes and long paths.
- Local upgrade smoke used two processes with a unique defaults suite and invented history. It checked scope, scan identity and bytes, absence of real grants and no resumed plan.

## Independent checks before designation

1. On a clean isolated Apple Silicon Mac verify the exact archive. Preserve quarantine. Test first launch without connectivity, Finder, Dock, About and a real upgrade with disposable fixtures. Check minimum OS separately. Do not change security preferences.
2. In Try Demo compare each shortcut with its button at 2, 12 and 20 saved scans. Check exact timestamp, bytes and change with different From and To dates. Repeat the 10 immediate edits and keyboard reversal. Include VoiceOver, long equal-size namesakes, two display scales, final rows and Reduce Motion on prepared profiles.
3. Follow the [controlled handoff](rc1-verification.md#controlled-handoff) for provider residency, live permissions, approved sandbox purchases, network observation and real recovery. Confirm working support and privacy destinations before store submission. Keep unobserved cases unrated.

## Isolated Mac evidence

- [Recovery](https://github.com/connectwithprakash/diskard/actions/runs/51105097612) passed on macOS 26 and Intel macOS 15, including synthetic grants, Trash, rescan, sandbox and native checks. [StoreKit simulation](https://github.com/connectwithprakash/diskard/actions/runs/51105097244) passed on Apple Silicon. This does not establish product availability in a storefront.
- [Intel fallback](https://github.com/connectwithprakash/diskard/actions/runs/51112405333) used the same sources with different runner labels and timeout. The build 19 process saved Demo history with an unconfirmed selection. Build 20 preserved the scope, history ID and bytes without resuming the plan. For 100,000 files across four launches per revision, median refresh across 12 samples was 631 ms on build 19 and 659 ms on build 20. Worst refresh was 1,059 versus 993 ms. Median cancellation was 123 versus 122 ms.
- Two supplemental Intel jobs were red. The window fixture stopped at a Metal loader assertion before the first window. [Intel StoreKit](https://github.com/connectwithprakash/diskard/actions/runs/51112405252) could not link the arm64 StoreKitTest framework on Xcode 16.4. Do not count either as passed.
- [Volume comparison](https://github.com/connectwithprakash/diskard/actions/runs/51105097607), candidate first. Both scans passed with approximately 1.08 million files and 91 skips. Build 20 initial and refresh were 135.16 and 104.09 seconds, compared with 88.20 and 91.91 on build 19. Refresh peak memory was 441 versus 446 MiB. A 196 ms task interval coincided with an 8 ms main-thread sample age. Maximum main interval on refresh was 31 versus 26 ms. Preserve order when interpreting these timings.
- Reverse order passed on a second macOS 26 runner. Build 19 initial and refresh were 96.44 and 81.04 seconds. Build 20 took 82.60 and 75.96 seconds. Refresh peak memory was 449 versus 437 MiB, maximum main interval 25 versus 26 ms. Both measured about 1.08 million files and 91 skips. The first revision was slower in each pair. These two runs cannot isolate a version effect. Rust scanner sources did not change.
- The [first ARM interaction run](https://github.com/connectwithprakash/diskard/actions/runs/51105097294) failed the exact viewport assertion. It did not record the actual dimensions before termination. A test-only window now bypasses desktop frame clamping and logs geometry before exiting on mismatch. [Rerun at b8ef9c3](https://github.com/connectwithprakash/diskard/actions/runs/51128409130) passed all 12 exact sizes and appearances on macOS 26, both persistent selections, RC04 at 2/12/20, RC03 at 10/10, keyboard visibility reversal, final recovery marker and separate build 19 to 20 Demo processes. It measures content layout independently of the visible desktop. Production window behavior is unchanged. The same rerun passed locally.
- On the ARM rerun, median 100,000-file refresh over 12 samples was 341 ms on build 19 and 344 ms on build 20. Worst was 575 versus 658 ms. Median cancellation was 73 versus 69 ms. The prior ARM run measured 386 versus 394 ms refresh. Keep raw ranges visible and investigate repeated outliers under matched conditions.
- [CI](https://github.com/connectwithprakash/diskard/actions/runs/51105097295) passed on the candidate revision after repeated runner allocation failures. Source validation used dedicated branches only.

## Beta 13 build 20 public verification

[GitHub prerelease](https://github.com/connectwithprakash/diskard/releases/tag/mac-v0.9.0-beta.13) at ac03d19. The public archive and checksum matched the private candidate byte for byte. [Safari and Finder](https://github.com/connectwithprakash/diskard/actions/runs/51146394282) reached the welcome screen on a fresh macOS 26 runner with quarantine intact. [Distribution and Demo launch](https://github.com/connectwithprakash/diskard/actions/runs/51146389946) passed on a separate runner. Independent review and controlled checks remain separate.
