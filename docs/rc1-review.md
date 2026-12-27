# RC1 preparation after Beta 14

## Independent review of build 21, December 27

Hold RC1. Run `02E58929-46B7-4664-AC26-7BB8A7DD9DE5` returned 12 reviewer notes, one consolidation and two shared captures. The independent Mac verified distribution (Q12a) and the icon (Q01c). Desktop control was unavailable. All 34 other checks remain unrated, including the populated History dashboard. Window registration time does not measure readiness.

| Observation | Disposition for local build 22 | Evidence still needed |
| --- | --- | --- |
| Q07c active dark sample scan label measured about 3.76 to 1 after sRGB conversion | Shared opaque launch button. Rendered component contrast measured 5.47 light and 10.24 dark across three titles at two scales. | Foreground window captures in both appearances and accessibility settings |
| Dim Try Demo | The screenshot shows an inactive window. Applied the shared style as a precaution. | Separate active and inactive captures |
| Q08a ambiguous scan scope | Demo now says “Only sample files are scanned.” | Blind comprehension check |

Local build 22 passed build.sh --scene-test, --offline-test and --test. The network-denied process confirmed loopback denial, synthetic leaf and ancestor blocking, receipt accessibility counts 2/2/1 and the final recovery marker. Cached History captures omitted sidebar content. Full-window review remains open.

The sandboxed scene exercised Return from Welcome through populated sample results, four Settings round trips and Review cancellation with keyboard reopen. Keep these developer checks separate from independent ratings. Retest the pinned public ZIP on a controller-capable Mac with a fresh UUID. Build 22 is private development work.

Still require the controlled checks in [RC1 verification](rc1-verification.md), including physical VoiceOver speech, macOS 14, disconnected first launch and upgrade, cloud eviction, network and energy observation, privacy URL and StoreKit sandbox evidence.

## Beta 14 build 21 public verification

[GitHub prerelease](https://github.com/connectwithprakash/diskard/releases/tag/mac-v0.9.0-beta.14) at 30624df. The public Apple Silicon archive matches the previously reviewed private candidate byte for byte. SHA-256 `8976d0554203e6521746afcfa280d20a2c6c376531c3f9a76dd7bf8822e1c707`.

- [Safari and Finder](https://github.com/connectwithprakash/diskard/actions/runs/51998373071) on fresh macOS 26.7.3 verified the original download digest, quarantine on the ZIP and app, signature and build. Gatekeeper remained enabled. Finder reached Welcome to Diskard after the standard Internet download confirmation.
- [Independent distribution check](https://github.com/connectwithprakash/diskard/actions/runs/51998372952) on a second Mac matched the checksum file, validated the signature and stapled ticket, received Gatekeeper acceptance and confirmed the extracted executable launched with --demo.

Hold RC1. Online first open does not establish disconnected launch, macOS 14 compatibility or VoiceOver speech. Use a fresh build 21 run UUID and keep build 20 scores historical.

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

## Private build 21 after History refinement

The candidate is 0.9.0 build 21 for Apple Silicon, source 30624df27876bd5bffec6006ddf4a04c1750e041. The subsequent public tag points to this same source. Review the notarized ZIP only. The preview in target/mac is ad hoc even though its filename matches.

- Diskard-0.9.0-build21-macOS-arm64.zip
- SHA-256 `8976d0554203e6521746afcfa280d20a2c6c376531c3f9a76dd7bf8822e1c707`
- Apple accepted the submission. After extraction the private review copy passed signature, hardened runtime, timestamp, ticket, sandbox and Gatekeeper checks and syspolicy_check distribution. vtool reported minos 14.0. The private vault copy matched the digest locally. Independent sync and opening remain separate checks.

Review notes. History combines the measured trend with end-date shares and the largest interval changes. Confirm that narrowing the dates changes the comparison while moving between scan points leaves the dates alone. Repeat rapid Documents search and cancel Review with a keyboard. Keep settings, permissions and personal files untouched. See [the draft support and privacy guide](mac-support.md). The in-app GitHub link returned HTTP 200. A published privacy URL is outstanding.

### Build 21 hosted verification

The [validation branch](https://github.com/connectwithprakash/diskard/tree/validation/mac-rc1-b21) runs synthetic app and source tests separately from the private signed artifact. The comparative baseline is the public build 20 tag at ac03d19419a2b79336c3643cdf35605a6bbc9ab6. Record the job outcomes below only after runner allocation and completion.

| Check | Evidence |
| --- | --- |
| [CI](https://github.com/connectwithprakash/diskard/actions/runs/51983089102) | Passed including the retried macOS job, Linux tests, Clippy, formatting and browser tests. |
| [Scene and offline](https://github.com/connectwithprakash/diskard/actions/runs/51983089042) | Passed on macOS 26. Settings, Review focus, keyboard and pointer selection and the offline fixture completed. VoiceOver scripting timed out with -1712. No spoken result. |
| [Trash and grants](https://github.com/connectwithprakash/diskard/actions/runs/51983089119) | Intel passed. The 26 runner was never assigned. Apple Silicon passed on macOS 15. |
| [Volume](https://github.com/connectwithprakash/diskard/actions/runs/51983089141) | Both orders passed on macOS 26. See paired evidence below. |
| [Interaction and migration](https://github.com/connectwithprakash/diskard/actions/runs/51983089095) | macOS 26 did not acquire a runner in either attempt. See Intel migration below. |
| [StoreKit](https://github.com/connectwithprakash/diskard/actions/runs/51983089017) | Passed on the macOS 15 retry. Simulation cannot clear the storefront gate. |

Hold RC1 for actual speech, physical keyboard navigation, focus, both scales and contrast, provider eviction, offline first open and upgrade on macOS 14, signed-app network observation, power measurements, privacy publication and storefront testing. No unobserved check earns a score. The separate private coordinator uses the exact review archive and B21 report names.

### Supplemental Intel checks

The alternate branch at 46ad894 changed only workflow configuration. Do not present Intel source tests as execution of the arm64 ZIP.

- [Intel fixture](https://github.com/connectwithprakash/diskard/actions/runs/51983089119/job/160723851395) passed nested selective moves, restored identity, preserved duplicate keeper, recovered developer artifacts, stale substitutions, cancellation, retry, bookmark separation, local history erasure and read-only grant denial.
- [Intel interaction control](https://github.com/connectwithprakash/diskard/actions/runs/51985109197) completed both comparison and migration stages. Four small cases per version yielded build 20 vs 21 median/worst milliseconds of 848/1417 vs 776/1099 for launch and 163/296 vs 166/235 for scan. Four large cases gave Stop 127/142 vs 129/130. The seed and verify processes preserved scoped Demo history without restoring or executing a plan.
- The overall interaction job and [scene control](https://github.com/connectwithprakash/diskard/actions/runs/51985109176) failed. The offline window probes stopped at the Metal loader assertion. The foreground scene lacked a completion marker. [Intel StoreKit](https://github.com/connectwithprakash/diskard/actions/runs/51985109204) lacked a compatible framework slice. The macOS 15 Apple Silicon simulation passed independently.

### Apple Silicon checks

The [macOS 15 recovery run](https://github.com/connectwithprakash/diskard/actions/runs/51985867893/job/160755614526) passed synthetic file identity, preserved keeper, selective Trash, recovery, retry, signed read-only bookmark denial and cross-launch scope separation. These are dedicated signed fixtures, not a first launch of the notarized distribution ZIP.

| Disposable host and order | Initial seconds, 21 / 20 | Refresh seconds, 21 / 20 | Peak refresh MiB, 21 / 20 | Stop ms, 21 / 20 |
| --- | ---: | ---: | ---: | ---: |
| [26, build 21 first](https://github.com/connectwithprakash/diskard/actions/runs/51983089141/job/160734351176) | 142.42 / 122.49 | 117.67 / 118.07 | 435 / 434 | 6 / 6 |
| [26, build 20 first](https://github.com/connectwithprakash/diskard/actions/runs/51983089141/job/160755619776) | 110.54 / 112.28 | 99.52 / 89.72 | 440 / 438 | 6 / 6 |
| [15, build 21 first](https://github.com/connectwithprakash/diskard/actions/runs/51985867885/job/160732673271) | 189.29 / 157.08 | 152.81 / 148.13 | 477 / 479 | 5 / 8 |

The macOS 15 reverse-order runner was never assigned. Initial scan order changed the outcome on 26. The reverse-order 26 refresh took 9.8 s longer on build 21 with different inventory counts. Keep refresh under observation. Two orders on different disposable machines cannot isolate a causal regression. Build 21's 217 ms task outlier occurred with a 15 ms main timer age. Maximum independent main interval was 38 ms across both 26 runs. No change to scanner concurrency on this evidence.

The [macOS 26 scene](https://github.com/connectwithprakash/diskard/actions/runs/51983089042/job/160733601751) confirmed four Settings returns, Review cancellation and Space reopen, network-denied test process, keyboard and pointer targets at 2/12/20 scans and receipt accessibility row counts of 2/2/1. The [first dedicated probe](https://github.com/connectwithprakash/diskard/actions/runs/51988616446) observed a running VoiceOver process but three empty phrase results. A successful workflow is not a speech score.

[Explicit modifier probe](https://github.com/connectwithprakash/diskard/actions/runs/51994747351/job/160760888005) on disposable macOS 26 confirmed VoiceOver running and Down, Down, Up selected indices 0, 1, 0. All three copied phrases were empty. This leaves speech unrated. On the independent prepared profile, listen to the mixed Demo receipt, verify exact result, amount and identifying path once per row, then check focus and speech when leaving the sheet. No clipboard or scripting grant is needed for a listening test.

## Build 22 host preflight and follow-up

The remote report 83BAFA12-6051-451F-9AE1-71BFD24C0591 confirmed ZIP hydration, digest, arm64 metadata, Developer ID, ticket and Gatekeeper on macOS 27.3. The session lacked a native controller. No launch, quarantine test, interactive rating or Quality Lead consolidation occurred. Preserve this as one host blocker. The private build predates RC07 changes. Do not assign the new source results to that archive.

The expected support document at docs/mac-support.md returned 404 on the GitHub default branch. Verify an externally accessible privacy URL before distribution. Keep real provider eviction, speech, energy, network observation, disconnected clean install and upgrade, macOS 14 hardware and approved StoreKit sandbox testing open.

## Build 22 independent review after restart

Run 8617701D-6C90-4F45-95F3-14105CD9657F was a separate successful dispatch on macOS 27.3 after controller restart. All 12 linked reports and the lead consolidation are recorded in the vault. Q01c, Q03b, Q03c, Q04a and Q12a passed. Leave 31 unrated. No confirmed P0 or P1. RC07 remained partial on the original ZIP. All 62 paired History keyboard transitions matched. Pointer preview and pin restoration, modal Tab order and spoken feedback still require direct verification.

First-01 is a P2 usability observation. The 3.81 GB folder led to a 33.8 MB document while Downloads held Field guide.pdf at 42.5 MB. The 100 MB discovery threshold excludes both. Retest with a separate largest individual file view before changing the default folder tree. When improving History guidance, name the Keep scan history toggle in Settings.

## RC07 source verification

[Final isolated run](https://github.com/connectwithprakash/diskard/actions/runs/52055768298) at b752e52 used matching app and test sources. The earlier [repeat launch](https://github.com/connectwithprakash/diskard/actions/runs/52053889007) showed the missing Close shortcut on 26 as well as 15. Route Command-W through the key Settings window and Command-O through the active storage window. Neither handler accepts other windows, attached sheets or extra standard modifiers.

Each OS passed two separate launches with four Settings closes per launch, main-window focus and Command-6 navigation. The direct menu inspection saw zero Command-W entries in eight trials on 15 and four on 26. Each process also passed Review cancellation, keyboard reopen and the Command-O transition to populated sample Downloads. Each OS passed network-denied regression including 12 window cases, 13 immediate edits and three receipt cases. These are in-process keyboard events, not physical input or VoiceOver. Retest the next signed artifact before RC1. No changes to the build 22 ZIP.
