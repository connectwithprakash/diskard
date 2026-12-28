# Diskard 0.9.0 build 27 | Private RC1 verification

Hold RC1. Build d626940 includes aaebffb. It checks the path before duplicate hashing and Xcode evidence reads and checks residency again on the descriptor. No production feature changes beyond those guards. The generated remote.ICLOUD fixture is a failure case for the final readers. A resident file is the positive control. Neither demonstrates what a real file provider does on eviction.

## Artifact

Use Diskard-0.9.0-build27-macOS-arm64.zip from the unpublished testing draft, asset 958679357. The local delivery copy and remote digest match 1846ea2000c41d47a4924c1f7522fa2cf6ec96bd59e042baaf81603a09212fec. Apple accepted submission 26553002-e137-4a35-b58c-c969244295b9. The re-extracted archive passed Developer ID, team, hardened runtime, entitlement, staple and Gatekeeper checks. Keep the testing draft unpublished.

## Evidence boundaries

- [Signed jobs](https://github.com/connectwithprakash/diskard/actions/runs/52305936098) use fresh hosted accounts, pinned inputs and generated folders. Each job tests one scenario. A quarantined Finder open uses an applied quarantine attribute. A successful upgrade requires reading the third file after replacing the app without another grant. Scripted restoration checks identity and content independently from the receipt.
- [Source checks](https://github.com/connectwithprakash/diskard/actions/runs/52305640887) use the same app source and a test workflow. Network denial applies to the test process. It does not verify a disconnected first install.
- [Volume probes](https://github.com/connectwithprakash/diskard/actions/runs/52306148928) compare the scanner against 1568276 in reversed orders. Ignore these measurements for signed app UI latency.
- The local locked workspace ran 59 passing tests. The native preview suite passed including RC24 and the resident control. Build 26 reviewer outcomes are historical only.

## Signed results

All ten jobs passed across disposable macOS 15 and 26 arm64 accounts. Both systems verified clean Finder launch, the saved Demo Downloads scope, live two-to-three-file grant migration, a 100,000-file scan with three new markers and relaunch, and selective cleanup. Cancellation left both files present. The single 101 MB target was restored by script with matching device, inode and hash. The bystander also matched. These tests did not exercise Finder Put Back.

| OS | Initial seconds | Refresh seconds | Sampled peak RSS bytes | PID socket samples |
| --- | --- | --- | --- | --- |
| 15 | 1.784 | 1.127, 0.732, 0.536 | 109477888 | 52 |
| 26 | 3.159 | 1.043, 0.746, 1.376 | 131760128 | 59 |

Times include UI polling. No Internet socket was observed in 111 samples with positive controls. Sampling can miss transient traffic. Neither host exposed energy. The 26 initial measurement exceeds the previous 1.735 s single observation on a different runner. Treat this as a signal to repeat under matched conditions. No attribution from one observation per host.

Q12a local archive audit found arm64, 0.9.0 (27), matching plist and executable minimum 14.0, strict signature and ten decoded icon representations. The deployment floor does not prove runtime behavior. The local network-denied suite confirmed loopback bind denial, RC24 and the light and dark window checks at 760×520, 850×572 and 940×640.

## Controlled volume measurements

The [baseline-first job](https://github.com/connectwithprakash/diskard/actions/runs/52306148928/job/161819591235) passed four roughly 1.08 million file scans and refreshes. In 26, 27, 27, 26 order, initial seconds were 125.47, 86.24, 115.82, 111.97 and refresh seconds were 99.33, 108.89, 111.41, 111.33. Stop took 6 to 8 ms in the probe. The largest sampled tick gap was 138 ms on the first baseline. Retain individual measurements when comparing run order.

The [candidate-first job](https://github.com/connectwithprakash/diskard/actions/runs/52306148928/job/161887988049) also passed. In 27, 26, 26, 27 order, initial seconds were 126.68, 124.14, 102.08, 93.49 and refresh seconds were 108.27, 107.23, 102.59, 106.31. Stop took 6 to 9 ms. At 224,224 visited entries the first build 27 refresh had a 271 ms task gap with main timer age 0 ms and maximum main interval 28 ms. The baseline 138 ms task gap had main timer age 12 ms. The observations do not establish a visible stall.

Across four refreshes per build, median seconds were 104.91 for 26 and 108.58 for 27. The 3.5% increase deserves monitoring. Same-build repeat variation and small samples limit attribution. The source probes do not exercise duplicate hashing or Xcode metadata reads on every inventory entry.

## Remaining evidence

macOS 26 source tests passed RC24, nested selective recovery, cancellation, retry, network denial and scene checks. The macOS 15 source job was cancelled with zero steps after eight attempts. The separate [StoreKit simulation](https://github.com/connectwithprakash/diskard/actions/runs/52342392196) also had zero executed steps after four attempts. Do not attribute those cancellations to Diskard. The signed matrix and volume workflows both completed successfully.

Use the build 27 matrix for outstanding checks. Prioritize a disposable provider with verified eviction and traffic observation, actual VoiceOver speech and keyboard traversal, macOS 14 and offline installation, and authorized Apple sandbox transactions. Verify mixed identities, grant revocation, Finder recovery, controlled history, energy and privacy separately. Keep the private archive unchanged while testing. No independent reviewer scores were transferred.

## Independent review handoff and follow-up

The synced vault was staged with the private archive, twelve assignments and a build-specific coordinator. Local readback verified the digest and active prompts. Receiving-device verification and independent ratings remain separate. Check RC22 keyboard timing, RC23 History and RC24 simulated eligibility after blind discovery. An unrated case is missing evidence, not a product defect.

[RC29 signed mixed fixture](https://github.com/connectwithprakash/diskard/actions/runs/52354187778/job/161929259556) passed on macOS 26. Two deep Unicode documents and a source file linked into the same tree yielded 16 bytes across three files. A marker produced 17 bytes across four files. The original content, inode identities and link relationship were unchanged. This used one grant. Overlapping grants remain covered by source tests only. The matrix marks eight additional checks partial from controlled evidence, without assigning independent scores.

The [combined macOS 15 follow-up](https://github.com/connectwithprakash/diskard/actions/runs/52353837937/job/161937410565) closed the earlier source-suite and local StoreKit simulation gaps. The second attempt passed grants, recovery, RC24 resident and placeholder controls, network denial, visual fixtures, Settings and keyboard regression, and HostedTests.TipChecks.testSimulatedTip. This establishes a simulated purchase only. Apple sandbox product and transaction behavior remains open.
