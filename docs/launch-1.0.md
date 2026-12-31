# Diskard 1.0 launch checklist

**Hold publication.** Keep [build 31](build31-verification.md) frozen. The reviewed Developer ID archive and the Mac App Store package need separate acceptance records. See [Apple's distribution channels](https://developer.apple.com/macos/distribution/).

## What can run before approval

On the release Mac run the following from the combined review checkout. Supply the absolute path of the private ZIP with its original checksum file beside it. The rehearsal checks the pinned digest, application identity, entitlements, signature, staple and Gatekeeper. It builds only the terminal binary and tests an extracted archive in a disposable home.

```sh
bash tests/launch_rehearsal.sh "$ARCHIVE"
cargo publish --locked --dry-run -p diskard-core -p diskard-tui -p diskard
```

- Rehearsed combined revision `16c1202`. All three 1.0.0 crates verified and each upload stopped at dry run. The extracted arm64 CLI reported 1.0.0. The interactive test checked cancellation, preserved fixture contents and terminal settings.
- [Five-target archive rehearsal](https://github.com/connectwithprakash/diskard/actions/runs/52989536131) passed all five checksum and extracted binary comparisons without distribution. The Apple Silicon and both x86 Linux binaries reported 1.0.0. Executing the Intel Mac and ARM Linux packages still needs compatible hosts.
- The tap updater matched the remote source. Four synthetic target pairs produced valid Ruby and a damaged archive was rejected. The live tap and all three live crate versions were 0.3.0. Actual upgrade tests require published assets.
- The build 31 private draft digest matched the signed local archive. The Mach-O deployment target is 14.0. A deployment target alone does not verify execution.

## Evidence still needed

Use disposable accounts and generated files only. Record build, OS, input method, before and after evidence and a negative control. Preserve the independent review scores.

| Owner | Required observation | Stop condition |
| --- | --- | --- |
| Mac QA | On an isolated Apple Silicon Mac running 14, verify first launch with quarantine intact, then repeat disconnected on a fresh snapshot. Separately upgrade a prior install offline, check saved grants and history, scan, cancel, retry and recover one selected fixture. | Security override, unexpected download, mutation or lost grant |
| Storage QA | In a dedicated test provider account compare an evicted fixture with a resident control. Observe residency and provider activity before and after scan, detail, duplicates and review. Avoid content reads by the test itself. | Unexpected hydration, selection or change to either file |
| Safety QA | Exercise overlapping roots, nested access loss and a protected project. Change one approved fixture between review and execution. Verify the receipt, retry scope, unchanged bystander and restored identity. | Silent skip, duplicate accounting, wrong target or stale retry |
| Accessibility QA | Navigate with physical keys and VoiceOver speech. Check search, Escape after Window menu, same-name items, chart alternatives, receipt and focus return at compact size with larger text. | Trapped focus, ambiguous identity or inaccessible action |
| Performance QA | Compare repeated scans on one host, scrolling and Stop latency. Check regular history and gaps across scopes. Preserve missing resource counters. | Cancelled work reappears or measurements cross scopes |
| Store owner | Verify distribution signing and provisioning for org.diskard.Mac, an install from the Store channel and a sandbox account for org.diskard.Mac.tip.coffee. Test cancellation, pending, verified purchase and unavailable store. | Real charge, paywall, incorrect product or missing recovery |

## Store listing draft

**Diskard**

See what uses your storage

Find the files and folders taking up space on your Mac. Browse storage by category, compare scans and review large files. Check each path before moving selected items to Trash. Diskard shows skipped locations and explains when an item needs another tool. Try Demo with sample data before choosing your own folders.

Core features are free. Diskard scans locally and requires no Diskard account. Moving files to Trash may leave disk space in use.

**Review notes**  Choose Try Demo to explore without folder access. Demo cleanup is simulated. For live review, choose a disposable test folder. Inspect a file, cancel a plan and confirm the file remains. Use Settings to check optional support outside Demo.

**Screenshots to capture on the Store candidate**  Show the category overview, a filtered file with its full sample path, the review tray before confirmation, a mixed receipt and History with a visible gap. Use fictional data and retain the Demo indicator. Verify the [support and privacy page](https://github.com/connectwithprakash/diskard/blob/main/docs/mac-support.md) anonymously after source integration. Check the page content against the actual Store package before submission.

## Launch sequence after approval

1. Confirm the integrated source contains the reviewed shared engine. PR #6 at `bce1421` lacks later inventory and artifact changes from the stacked branches. Review the stack from #15 down through #10, preserve all changes and recheck the resulting #6 diff against main. Repeat CI, the dry run and the rehearsal on the exact proposed revision. Do not merge #6 during preparation.
2. Obtain separate approval for Store submission. Verify the Store-signed package, screenshots, free pricing, privacy answers and manual release setting. Wait for review and explicit launch approval.
3. Merging #6 triggers Rust publication. Verify the v1.0.0 tag, all five archive and checksum pairs and registry downloads in dependency order. Confirm GitHub's latest stable release is v1.0.0 for the Homebrew synchronizer. Test a clean install and an upgrade from 0.3.0 in separate disposable prefixes.
4. Coordinate Store availability and check a fresh listing install. If direct Mac distribution is approved, use a new mac-v1.0.0 release with only the pinned ZIP and sidecar, leaving the Rust version as latest. Never publish the multi-build QA draft. The beta script rebuilds and the checked-in public validation pointers refer to Beta 14. Verify the exact stable download before changing those pointers.
5. If any check fails, stop the remaining rollout. Record published surfaces and hashes. Resume only verified missing steps. Never overwrite released bytes or silently reuse an altered candidate.

## Draft release notes

Diskard 1.0 brings storage exploration and selective cleanup to Apple Silicon Macs. Compare scans of the same folders, inspect large files and duplicates, and review each eligible item before moving it to Trash. Try Demo uses fictional data. Skipped locations and estimates are identified separately.

The terminal release includes the diskard command, interactive interface and versioned diskard-core and diskard-tui libraries. Before automating cleanup, review the [1.0 command and library contracts](v1.0.md) and test against a disposable directory.
