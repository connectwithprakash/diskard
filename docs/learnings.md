# Diskard project learnings

Observation → evidence → decision → next check

Keep this log selective. Cover product discovery, design, implementation, testing, distribution and maintenance as evidence emerges. Record what failed and what worked, including cases that contradict earlier assumptions. Use dated entries with a source, outcome, limits and next check. Link to repo artifacts, never raw sessions, real file inventories or personal paths.

## 2026-12-15 | First prototype

| Observation and evidence | Decision or correction | Limit and next check |
| --- | --- | --- |
| The [three variants](../prototype/compare.html) used the same sample scan. The chosen direction combines A's list, B's ring and C's history. | Compare one user task against constant data before choosing a layout. Preserve the alternatives for reference. | This is a design preference. Test whether people can find the largest change without coaching. |
| The original category summary could show Documents totals without letting someone inspect one installer. [S2 and S3](../prototype/STORIES.md) now cover drill-down and locked resources. | Prototype the path from summary to the smallest actionable item before expanding feature breadth. | Mock folder names do not establish native file ownership or deletion safety. |
| [The cleaner](../crates/diskard-core/src/cleaner.rs) adds finding sizes to freed_bytes even in Trash and dry-run modes. | Separate proposed, moved and measured bytes in the UI and future engine contract. | The engine remains unchanged. Test real volume deltas on isolated fixtures. |
| Drill-down coding started before stories were written. Five [browser scenarios](../prototype/flows.test.cjs) subsequently passed across six stories, including deselecting 2.1 GB from a 4.1 GB plan. | Write the observable outcome and reversal path first. Test mixed categories and cancellation as well as successful cleanup. | This run was retrospective. Verify the test fails before implementing the next new behavior. |
| Browser verification used Playwright available from a neighboring checkout. Desktop and phone widths were checked. | Treat a passing local run and reproducible setup as separate claims. | Verify a clean dependency install and independent CI run. Keyboard, assistive technology and native behavior remain unverified. |

## Candidates for later agent-stack review

| Candidate | Evidence still needed |
| --- | --- |
| Compare UI variants with one dataset and one task, then exercise the complete chosen flow. | Repeat on a second design decision and record where this added value or wasted effort. |
| Pair each consequential action with an observable cancellation, failure or recovery scenario. | Try on a second workflow and capture a regression it catches. |
| Explicitly report the boundary between simulated state, engine effects and verified outcomes. | Check transfer to a different application with persistent side effects. |

At a milestone, review candidates for recurrence, counterexamples and relevance outside Diskard. Prefer updating an existing skill when it already owns the procedure. Keep product-specific details here. No skill changes have been made.

## 2026-12-15 | Planning through v1.0

| Evidence | Decision | Next check for agent-stack |
| --- | --- | --- |
| [Explorer navigation](../prototype/explorer.js) resets query and sort. S2 checks filtering within one view. Neither establishes that returning users resume their investigation. | Give transitions between screens their own checks. C08 specifies the return path and missing-row fallback. | Add a failing return-path test before changing navigation. Check another flow for the same gap. |
| [S4 and S5](../prototype/flows.test.cjs) exercise one browser journey. A simulated restoration cannot demonstrate native recovery. | Keep scenario IDs separate from release stories and label the verification environment for each. | Compare the native E06 recovery result with the simulation before proposing guidance on coverage claims. |
| Whole-volume usage and a granted folder inventory answer different questions. The prototype uses one fixed sample. | A01 and B04 test incomplete coverage. B05 separates volume totals from examined files. | Try explicit folder grants on a test Mac. Record what was observable and how a user interpreted the discrepancy. |
| The initial feature list included background monitoring before app access was proven. | Move the access and Trash experiment to v0.3 and defer background features. | At milestone exit, record whether this prevented rework or delayed useful feedback. Treat the sequencing as a hypothesis. |

For each milestone, record the story, expectation, observed result, evidence link, consequence and next check. Include cases where the process added friction or failed. Before proposing a skill edit, identify a second example or counterexample and the existing skill that would own the change. Keep any proposal separate from project requirements.

## 2026-12-15 | v0.3 technical validation

| Observation and evidence | What changed | Candidate for agent-stack |
| --- | --- | --- |
| The [signed app](../probes/macos/main.swift) read the opened fixture and failed on an otherwise identical sibling. A second launch reversed the grant and rejected the old move with error 513. | Keep authorized scope visible. Test a known forbidden neighbor beside every permitted fixture. | A positive test alone cannot detect an accidentally unsandboxed build. Pair it with a negative control, then independently inspect both fixtures. |
| The [fixture driver](../probes/macos/fixture.py) checks file contents after the application exits. A dry run, mock backend and native Trash round trip establish different facts. | Record the environment and side effects for each gate. Keep build-only CI separate from desktop validation. | This supports the earlier proposal to distinguish simulated state from verified effects. Try it on another integration before generalizing. |
| A first cancellation at the root proved an early stop but skipped enumeration. [The revised probe](v0.3.md) crosses the Swift boundary at 128 entries and injects an old callback after restart. | Make the test enter the state it claims to interrupt. | Require evidence of work before cancellation, then validate late events and independent restart. |
| The existing smoke test could use a developer's home, while macOS temporary roots can contain symbolic aliases. | Give CLI children isolated home directories. Resolve the trusted fixture parent before constructing deliberate symlink test cases. | Document fixture scope and isolation assumptions. Never canonicalize the very link a negative test is trying to reject. |

The permission experiment resolved whether a temporary explicit grant could support the basic workflow. It does not establish a particular store outcome. During B02, check whether saved grants and user revocation preserve the same boundary.

## 2026-12-15 | Release automation

The public release was v0.2.0 while the tap still served v0.1.1. The repository relied on bot-created tag and release events, and the cross-repository token was absent. The [release flow](releases.md) now calls distribution directly and gives the tap responsibility for verifying its own updates. All four v0.2.0 archives matched their checksums. A deliberately mismatched test failed as intended.

For agent-stack, trace each handoff from creator identity to trigger, permissions, artifact readiness and installed version. A passing tag job alone proves little about downstream delivery. Verify the first new release end to end before generalizing this pattern.

## 2026-12-15 | v0.3.0 publication and recovery

| Evidence | Outcome | What a release skill should check |
| --- | --- | --- |
| [Release run](https://github.com/connectwithprakash/diskard/actions/runs/49384133385) exposed a public tag before any files were present. One Mac runner timed out before starting. | Retrying failed jobs retained four builds. All five final archive hashes, executable entries and processor architectures checked out. | Separate tag visibility, artifact readiness and package availability. Distinguish runner allocation from compilation failure. |
| GitHub received HTTP 403 on crates.io upload. Local Cargo published core, TUI and CLI from clean commit 6b48ab7. | Each registry archive matched its index digest and embedded source SHA. A fresh version-pinned installation passed. The successful retry after publication cannot establish that the original credential works. | A successful workflow may have bypassed the step under investigation. Verify which branch ran and test authentication separately from retry logic. |
| [Tap sync](https://github.com/connectwithprakash/homebrew-tap/actions/runs/49387899923) updated the formula at 6951387. | The installed Homebrew executable matched the Apple silicon release byte for byte. The formula test passed. The GitHub, Cargo and Homebrew executables all reported 0.3.0 and passed the same seven-byte JSON and dry-run fixture. | Treat a successful install, the resolved executable and a behavioral check as separate evidence. Only Apple silicon executables were run. |

The next release must demonstrate an actual authenticated CI upload. Do not republish immutable versions or create a synthetic release to test credentials.

## 2026-12-15 | First scan prototype

The two B01 to B07 scenarios failed first at the missing chooser. After implementation the screens looked correct but Playwright caught a page error. A document-wide checkbox handler treated folder grants as cleanup selections. Restricting it to item checkboxes let all seven scenarios pass. Keep page-error checks alongside visible assertions when combining flows.

The sample folder model uses one category per location. Verify mixed file types, grant expiry and partial results in the native app before closing the B stories.

## 2026-12-15 | Native scan and agent-stack testing

The first [Swift fixture](../apps/macos/Tests.swift) reported unknown capacity. Logging the skipped reason showed that Foundation returned a path through the /var symlink even after resolving the temporary URL. Creating fixtures under /private/tmp fixed the test while preserving Rust's link exclusion. Assert coverage before diagnosing storage arithmetic.

Keep UI rendering, state tests and OS permission checks separate. The [sandbox harness](../apps/macos/Sandbox.swift) reused the two-launch probe fixture with the production store, bridge and read-only entitlements. The first launch excluded the sibling. The second measured 2,050 files after restoring the first bookmark and granting the second folder. This covers a stable local signature. Recheck after signing changes. The [verification record](v0.4.md) keeps picker and keyboard acceptance separate from rendered screenshots.

## 2026-12-15 | Verify the actual control

The angle lookup tests passed while real ring clicks left the prior category selected. Compare a different segment, row and shortcut against the same fixture and inspect selected state in the accessibility tree. The explicit tap handler passed this check. Screen reader speech remains a separate check.

A saved grant can expire before Rust receives the roots. Compare requested and active scope when deciding completeness. The [native checks](../apps/macos/Tests.swift) now exercise an expired grant alongside a readable folder and recovery. Use a separate bundle identifier when testing onboarding against a Mac with real grants.

## 2026-12-15 | Proving permission changes

A picker returning the disk root and a successful directory open both looked like proof of access. The [isolated volume probe](../apps/macos/VolumeProbe.swift) could already open four top-level directories before consent, while Rust skipped both synthetic roots. One user approval changed the count to two readable files. Verify the negative control, grant, relaunch, removal and second relaunch on the same signed build. Test a wrong selection as well. Keep the probe's traversal bounded independently of the grant and distinguish permission evidence from scan performance and distribution approval. [Results and limits](v0.4.md#startup-volume-acceptance-scenario).

## 2026-12-15 | Prove traversal separately from direct access

The [first VM scan](https://github.com/connectwithprakash/diskard/actions/runs/49482364519) found over a million files while missing a marker the same app could measure directly. A parent can deny enumeration even when a descendant is accessible. Place known markers in distinct parts of the tree and verify their contribution to the full result. Do not drop an explicit grant merely because an ancestor is also selected. Deduplicate in the scanner.

The [passing validation](https://github.com/connectwithprakash/diskard/actions/runs/49488729699) combined two specific grants with the startup disk and preserved an intentionally denied subtree. Record grant mechanism, OS, scan scope, cancellation and exact commit alongside elapsed time. A large count, an opened directory, or a clean exit alone cannot establish coverage. Keep paths out of public logs and record which checks use a test harness versus the interactive app.

## 2026-12-15 | Verify the packaged Mac binary

The Info.plist and deployment environment said 14.0, but the initial Mach-O load command said 26.0. Pass the target explicitly and compare the load command to the plist. The local binary also contained build paths. The preview build remaps them and checks the output. Repeat signature and checksum verification after downloading the actual archive.

## 2026-12-15 | Returning-user layouts and drill-down

The first-launch render missed the saved-grant state with no snapshot. That state vertically centered the header. Include fresh, returning without results, restored, refreshing and partial states when testing scan UI. Check that a category click reveals new evidence such as a bundle path. A highlighted total alone cannot establish drill-down.

An ordinary command-line fixture could not reliably create persistent scoped grants. Keep synthetic expiration coverage there and verify successful restoration with the signed two-launch harness. Test the report separately from the permission bookmarks. See [v0.4.1](v0.4.1.md).

## 2026-12-15 | Comparing grouped scans for agent-stack

Use a pinned baseline and candidate in alternating pair order on the same disposable machine. [The v0.4.1 comparison](v0.4.1.md#release-evidence) showed a 46-file spread even with fixed markers. Compare exact marker sizes and per-run accounting before interpreting changes in global totals. Verify complete group totals before enforcing a display limit. Test the cap, ordering, remainder and identical bundle names independently. Record peak process memory, stop latency and main actor intervals separately. Two samples per build are insufficient evidence for a general speed claim.

## 2026-12-15 | Native sidebar verification

The offscreen hosting view produced a blank native split-view sidebar. The running app showed category rows, selection, disk capacity and Settings. Check native sidebars in a real window and inspect the accessibility tree. The first Settings render displayed toggle titles, but the accessible names only exposed their descriptions. Explicit labels fixed that discrepancy.

For B12, an isolated review app scanned a fixture with 42,000 nested directories. During refresh, Settings showed location controls disabled and both launch preferences enabled. Folder controls recovered on completion. Selection survived refresh, sidebar collapse and resizing. The Swift store regression covers switching during a scan and falling back when a category disappears. Keep permissions and navigation in separate disabled scopes.

## 2026-12-15 | Testing a native explorer for agent-stack

Treat scan accounting, page composition, native layout and external handoff as separate checks. With two demo.txt files in different directories, verify the full path and byte count after filtering. Atomically replace one file and then substitute a symlink before requesting preview. Both cases must fail closed even if another match exists. Test the surviving ancestor after refresh. An identifier check before handing off a URL cannot guarantee that the path stays unchanged while another process opens it.

A SwiftUI hosting capture triggered onAppear and reloaded a populated page. Reuse a page within its scan generation and reload when the underlying index changes. Offscreen captures do not establish the appearance of system materials or prove that Finder selected the file. Record live handoff separately when desktop capture fails. See [v0.5](v0.5.md).

## 2026-12-15 | Native focus and scrolling for agent-stack

A small matching set hid two C08 failures. Use more than a page of matches, leave the text field focused, advance a page, scroll partway, switch categories and return. Repeat with sidebar focus. Record page number, scroll value and focused element separately. The first run reset both page and scroll. Ignoring identical binding writes preserved the page. Restoring the native clip view offset preserved the partial row through two switches on macOS 26. Verify the Finder selected URL and preview contents with different same-name files. After Escape, assert that the inspector actions are still present as well as keyboard focus.

## 2026-12-15 | Cloud and refresh checks for agent-stack

Read back filesystem flags after creating fixtures. A temporary file accepted chflags without retaining SF_DATALESS. Test the bit mask independently and use a same-name local control for the .icloud case. Neither proves a real File Provider avoided a download. Check directory ancestors before enumeration as well as the preview target.

[The v0.5 VM](v0.5.md#release-evidence) reached 362 MiB on the first scan and 676 MiB on refresh. Measure both while keeping the old index queryable. Separate a tested source revision, the locally packaged binary and a runtime actually exercised. A deployment target and weak symbols alone cannot prove minimum-version runtime compatibility.

## 2026-12-15 | Validating index memory for agent-stack

A bounded response can hide unbounded work. The prior explorer sent 100 rows but retained every visible row while preparing a page. Test exact page multiples, missing focus and raw filename bytes. Measure peak resident memory in fresh processes with both index generations live. Compare [paired scans in opposite orders](v0.5.md#post-release-memory-comparison). The peak reduction repeated while refresh delays differed by more than 40 seconds. Report timing separately and retain the slower run. When a hosted job fails, distinguish runner allocation from a failed test and verify the specific retry attempt.

## 2026-12-16 | Comparable refresh timing for agent-stack

The previous refresh clock included two page queries. Copy the same measurement harness into both checkouts and stop clocks before assertions. Record wall time, process CPU by mode, peak memory, progress thresholds and main actor scheduling gaps separately. [The v0.5.1 comparisons](v0.5.1.md) showed lower peak memory in both orders, while the second build refreshed faster on each host. Changing hardware alongside order prevents attributing time differences to either variable alone. Retain slower observations and disclose unresolved outliers.

A hosted runner allocation timeout can occur without a single test step. Check the job annotation before changing product code. When switching images keep each comparison on a single machine and verify the candidate source diff and public release digest.

## 2026-12-16 | Read-only planning for agent-stack

Use sparse fixtures with known logical sizes to test large totals without allocating gigabytes. Recheck linked names, a replacement after the review opens, and the effect of filtering on selection separately. In the sandbox, resolve the account home separately from the container home. Never hardcode fixture paths into the production allowlist.

A 124-character cache filename made a poor heading even after truncation. Show the item type and size once and retain the exact path in details and review. Check actual accessibility focus when a sheet opens. The initial onAppear assignment landed on Remove. Explicit default focus and a deferred focus assignment put Cancel first. A standalone card render can validate wrapping when desktop automation expires. It cannot verify the entire window. See [v0.6 evidence](v0.6.md).

## 2026-12-16 | Separating feature cost from refresh variance

[The v0.6 release comparison](v0.6.md#v060-release-investigation) reproduced the slowdown in one order and reversed it on a second VM. Keep both observations. Run the new feature enabled and disabled on identical files within one process, with warmup and reversed order. Verify that enabling it actually produces the expected ranked entries and preserves every byte. Pair this with full-volume measurements. Do not extrapolate fixture timings to arbitrary drives or attribute kernel CPU changes to a particular syscall without tracing.

After a matrix job allocation failure, retry just that job. Keep the original successful job's log and identifier. Fetch each log directly when the aggregate log request fails on an unallocated job. Check the final workflow conclusion, release tag and public digest independently.

## v0.7 | Testing the write boundary

The [isolated Intel probe](https://github.com/connectwithprakash/diskard/actions/runs/49655459819/job/152939466387) moved a file by reference, preserved an occupied destination and restored the original bytes. A second launch received Cocoa 513 for the earlier folder. For agent-stack, separate a fresh editor grant from persisted read access and test the real plan executor separately from an API probe. Verify a sibling and the restored bytes outside the app.

The [first executor test](https://github.com/connectwithprakash/diskard/actions/runs/49658275604/job/152949571320) skipped a valid local fixture even though the Foundation probe passed. On a local file the optional ubiquitous resource value was nil. Use FileManager’s Boolean query alongside the existing local, resident, readable and identity checks. A test double for the whole executor would miss this failure.

The [corrected signed executor on Intel](https://github.com/connectwithprakash/diskard/actions/runs/49658958085/job/152952017937) restored both Downloads and npm fixture bytes. The sandbox rejected a write-only open on the saved read bookmark. The outer driver also confirmed the substituted link and unselected files survived. In a separate local SwiftUI build with simulated moves, Cancel retained focus after Check plan and the receipt reopened after Done. Keep the three claims separate in agent-stack guidance. A signed executor test covers file operations, an independent observer checks collateral effects, and a running view checks focus and transitions.

## v0.7 publication | Distinguish unavailable runners from failed tests

The first arm64 job never acquired a VM. Retrying only that job on the same commit [passed on macOS 26.7.3](https://github.com/connectwithprakash/diskard/actions/runs/49658958085/job/152963268179). Record the attempt, runner image, checked-out SHA and behavioral evidence before changing code for a cancelled check. For agent-stack release verification, compare the draft and published bytes independently and parse entitlements from the extracted app. On this host, `codesign -d --entitlements -` produced a human-readable dictionary. Adding `--xml` let the verifier compare the complete entitlement set.

## v0.8 | Prove the artifact layout first

A generated Swift package built under Xcode 27.2 produced a Mach-O object under Objects-normal, an adjacent LinkFileList naming it, and a UUID activity log registered in Logs/Build/LogStoreManifest.plist. The project folder alone also held package metadata. Use a disposable tool-generated example to choose positive evidence and pair it with lookalikes. Never infer ownership or inactivity solely from a folder name or age.

[The first hosted Xcode run](https://github.com/connectwithprakash/diskard/actions/runs/49664266252/job/152970929183) rejected the generated object. A local reproduction showed Xcode recorded /tmp while the inventory used /private/tmp. Verify the fixture’s linker entry with samefile and physical path equality before normalizing the fixture alone. Keep exact evidence matching in production. Internal workspace access dates and build recording times also survive filesystem timestamp changes. Test an old file with recent internal activity after confirmation.

Filtering by a copied file path exposed a search gap. Searching the parent and filename separately misses queries spanning the final slash. Verify identical eligibility through both a scoped group and full-path search, including locked neighbors.

[Apple Silicon recovered both generated files](https://github.com/connectwithprakash/diskard/actions/runs/49675776174/job/153011650608), while [the Intel fixture](https://github.com/connectwithprakash/diskard/actions/runs/49675776174/job/153011650081) observed no activity log immediately after xcodebuild exited. Treat process completion and artifact readiness as separate test assertions. Wait with a deadline for a complete gzip stream, matching manifest record and stable timestamps. Fail closed if the evidence never appears.

[The final two-platform run](https://github.com/connectwithprakash/diskard/actions/runs/49681257465) passed for de92eb8. Both machines rejected the two old targets after recent workspace access was injected between confirmation and execution, then recovered the original bytes with inactive metadata. For agent-stack, pair a real tool-generated positive case with a changed-record negative case, independently verify collateral files, and track rendered UI and live interaction evidence separately. The compact SwiftUI renders passed visual inspection. The live automation session expired.

## v0.8 release checks

A standalone SwiftUI render and an accessibility tree both contained the expected group controls, but a live 800 by 560 window clipped the filter and sidebar after expanding Docker. Bound the investigation pane to the space left by its parent. A fresh native fixture then showed the controls in place, accepted keyboard filtering, distinguished both projects, retained the filter on return and kept protected files locked. For agent-stack, check visible placement and a real follow-up interaction after expansion. An accessibility node alone cannot establish reachability.

The [first paired run](https://github.com/connectwithprakash/diskard/actions/runs/49710649861) showed opposite timing differences with reversed order. Peak refresh memory was higher in both v0.8 trials by 27 and 19 MiB. Removed a retained group reference from every directory. Aggregate using borrowed paths and determine membership only for scoped queries. Keep CPU, memory, elapsed time and execution order separate when assessing regressions.

The [final comparisons](https://github.com/connectwithprakash/diskard/actions/runs/49712869525) measured a 10 to 18 MiB refresh peak difference. In the slower v0.8 refresh, 55.6 of 56.2 extra seconds were already present at the last traversal checkpoint. Separate traversal from aggregation before blaming a new grouping pass. Record the remaining memory difference without attributing a precise improvement across different VMs.

A hosted Xcode run produced zero registered build logs after three builds. A readiness check must distinguish missing records from delayed files and multiple valid outputs. Require a complete registered log, bound the retries, and keep the retry outside the cleanup operation. A local mixed-log test accepted just the complete registered file.

[Both platforms passed together](https://github.com/connectwithprakash/diskard/actions/runs/49716258090) after requesting explicit Xcode result bundles during fixture setup. Keep the exact manifest requirement and record which stage fails. This successful run does not guarantee that every Xcode environment will produce activity logs.

## v0.9 | Validate identity across process boundaries

A disposable signed app tested a real security-scoped bookmark across two launches. The volume UUID and directory inode stayed stable, a sibling differed, and an atomic write in container Application Support survived relaunch and could be removed. Use a separate aggregate schema with hashed identity. Never serialize a scan report to implement history because a report also contains paths and suggestions. Exercise privacy changes while work is in flight.

### v0.9 verification lessons for agent-stack

- Test summary preservation in a signed fixture with a durable bookmark. Temporary grants can legitimately lack a launch summary. Split those assertions by access mode and use unique fixture directories to avoid unrelated rename collisions.
- Give a scan a capture token at start. Rotate it on erasure or preference change. Verify that disabling and re-enabling while a scan runs cannot repopulate history.
- Exercise real controls and render the detail pane independently. A full split-view bitmap missed text even though accessibility exposed the controls. Direct light and dark renders revealed identical labels on scans completed within one second.
- Serialize local test and archive builds sharing the same Cargo target. Changing remap flags during Swift linking caused the static library to change beneath the linker.
- [Repeat with the new code bypassed](https://github.com/connectwithprakash/diskard/actions/runs/49724395792) before attributing a stall to it. The largest refresh polling gap remained 250 ms with history scope checks skipped. Collect a timestamp and scan phase for each long gap in future benchmarks. Keep UI latency, worker traversal and history persistence as separate measurements.

### v0.9.0 beta 1 responsiveness

Use two independent clocks when diagnosing apparent UI stalls. In the [paired diagnostic run](https://github.com/connectwithprakash/diskard/actions/runs/49727600579), a Swift task resumed after 280 ms during traversal. The main dispatch timer had just run 10 ms earlier and its worst interval was 26 ms for that scan. A delayed task alone cannot establish UI starvation. Log the phase and progress at the delay. A dispatch timer also cannot measure a rendered frame.

Check observable fan-out separately. Before the change, 1,000 progress updates produced 1,000 store notifications, including observers that read disk capacity. A dedicated progress object delivered 1,000 counter notifications and zero store notifications. Keep a positive control for lifecycle notifications. The hosted scan harness has no SwiftUI window and cannot establish the user-visible speedup.

### Native icon testing and agent feedback

Check the icon resolved by NSWorkspace for a freshly extracted app. An icon file inside a signed ZIP alone does not prove the system selects it. A sandboxed query returned a blank image here. A query with access to macOS icon services returned the segmented D. Use distinct archive names for builds sharing the same marketing version. For parallel testers, verify the setup commands in a disposable directory and keep one linked report per run to avoid competing edits to a synced note.

### Quality review pilot · build 9

Two artifact checks passed out of 36. Normalizing by the two observed results alone would have produced 80/100 despite no exercised user journey. Keep evidence coverage independent of quality, withhold the total for incomplete categories and check release blockers separately. A single coordinator should reconcile overlapping reports against stable check IDs. Test a score reader with empty cells, duplicates, invalid values and altered weights as well as perfect scores.

Proposal for agent-stack: trial the review with independent reviewers and a retest before extracting a reusable app-quality-review skill. Keep the scoring method, evidence contract and release gates separate from app-specific fixtures, platform assumptions and local vault paths.

### Cross-device review

Pin the release tag, build number and independent digest in reviewer instructions. Test an anonymous download in an empty directory. Keep the assignment and report template portable, and provide the discovery tester only the prepared fixture before revealing expected paths. Local vault verification cannot demonstrate remote sync or Gatekeeper acceptance.

### Demo reviews across devices

A design reviewer stopped before launch because all work required a disposable account. Separate the evidence needed for UI tasks from evidence that requires real file operations. Provide a no-grant sample session for the former and retain isolated machines for the latter. Mark simulated outcomes in each report. A successful rehearsal leaves real performance, permission and recovery claims open.

Choose the data source before constructing any service that can restore a grant or start a refresh. Test a cold demo launch between two live launches with a saved grant and automatic refresh already enabled. Prove both that the demo cannot read the fixture through that saved grant and that the later live session can restore it. A fresh profile alone misses this failure. Shared entitlements make this a regression test for application behavior, not a second OS sandbox.

Use one tagged artifact with a visible mode label and a deterministic launch argument. Include a reset, partial results, a known signed delta and a recoverable failure. Verify the unassisted welcome route separately from automated launch. Pin the digest in the assignment and archive prior scores before distributing new prompts.

### Developer ID distribution

The build 11 local preview passed its own designated requirement but failed the explicit Apple Developer ID Application requirement. Check certificate type and team before submission. Keep preview and stapled artifacts in distinct directories, compute the release digest after stapling, and reject the ad hoc preview as a regression test. A successful negative test does not qualify a release. Track public-download assessment and a Finder first launch as separate evidence.

[Hosted build 11 check, attempt 2](https://github.com/connectwithprakash/diskard/actions/runs/50010438623/attempts/2) passed the preview rejection step on macOS 26. Attempt 1 never acquired a runner. Inspect step outcomes after a retry. The public launch step was skipped because no signed digest existed, so the green run supplies no evidence of Gatekeeper acceptance.

### Signed Beta 4

Use plutil to normalize entitlements before signing. Request XML explicitly when reading the signed permissions and compare the parsed values to the source. Verify the stapled ZIP after public download. The hosted process path included /private, so compare executable identity with samefile and verify the launch argument separately. The hosted Mac accepted Developer ID and launched the demo. Record browser quarantine and first-open interaction separately. Keep the signing key local unless a protected signing runner is provisioned.

### Browser and Finder first open

[Beta 4 build 11 passed](https://github.com/connectwithprakash/diskard/actions/runs/50512258486) on a clean hosted macOS 26.7.3 Mac with assessments enabled. Safari asked for download permission on the GitHub asset host, extracted the app and moved the ZIP to Trash. Compare the original digest and preserve quarantine on both artifacts. Finder displayed ordinary Open consent and both welcome actions appeared. Check SwiftUI accessibility descriptions as well as titles and values. Limit automated consent to the expected host and ordinary download prompt. Report security blocks separately. This run ends before mode selection.

### Build 12 review loop

Equalize file sizes in identity tests so that labels distinguished only by size fail. Check the field editor and page after navigation. Seeding a requested page before initial index load can silently test page one. Restoring on every load risks stealing focus from paging controls. Inspect both category and total rounding. A cached AppKit view can omit sidebar material even when the content pane renders. Treat those areas as unverified.

### Beta 5 distribution

Notarize the tested candidate and preserve its original ZIP separately. Stapling changes the digest. Pin only the verified public digest in the test kit, automated download check and coordinator instructions. Read the expected Finder build from the checked-out Info.plist to avoid silently testing an older release. Gate promotion on actual welcome controls after browser quarantine and normal consent. Keep reviewer scores independent from distribution checks.

### Beta 6 · Editing continuity

A focused field can still replace the query on the next keystroke. Test both a caret and a selected substring after changing categories, with a real field editor, page two and a nonzero scroll position. Compare selection and offset numerically. A zero-to-zero scroll comparison missed this risk.

Run DISKARD_WINDOW_QA=1 NSUnbufferedIO=YES bash apps/macos/build.sh --test on a graphical Mac. Inspect target/mac/Inspector and Window PNGs for both sizes and appearances. These are content bounds, not independently measured outer window dimensions. Hosting captures miss sidebar materials. Require a packaged resize and VoiceOver pass before closing those checks. Read back rendered assignment wording as well as checksums after templating a private handoff.

## Beta 7 · build 14 · first input and rendered evidence

The build 13 reviewers reported that immediate typing replaced an entire selected search once in three tries. The settled range check passed while a new first-responder insertion test returned x instead of Fix notes. Apply the saved selection during AppKit's selection notification. Keep both an immediate edit and a settled scroll/range check. The harness exercises the editor directly, so independently repeat the shortcut and physical key path.

With a populated tray at 760 × 520, the category heading was visible but no category row was visible. Check for usable content, not just section titles. Reducing the ring and tightening the capacity stack exposed two rows. Derive chart hit testing from the rendered diameter. Bitmap caching missed sidebar and glass layers. Capture the sidebar separately and require in-window verification before claiming contrast or integrated layout. Query expanded matches to populate the Downloads fixture instead of assuming a folder row exposes its children.

A screen bitmap omitted an attached sample-location sheet in all six Sample Mac inspector cases. An in-process AppKit traversal exposed it. Reset modal state between fixtures and assert window.attachedSheet is nil before accepting an unobstructed capture. A window title alone is insufficient accessibility evidence. Record child roles and verify spoken navigation separately.

## Beta 8 · Verify structure, identity and scope separately

A visible stack of receipt cards with individual spoken labels still appeared as one text child in the build 14 external audit. Build 15 uses native list boundaries. Exercise two successes, a mixed result and a one-item retry. Count the resulting accessibility rows (2, 2, 1), check each label against its source identity, and require a separate spoken test. A synthetic tree count alone cannot verify reading order.

The old volume driver printed product versions from a previous milestone. Use generic candidate/baseline labels and record the exact Git refs and run order in the evidence. Compare both orders. Report app-window readiness and the time to a completed screen separately from human interaction and first visible pixels. Treat CPU and peak RSS as distinct from energy. A stop-to-model interval cannot establish visible feedback latency.

The history fixture now brackets each time cutoff by one second and exercises exact positive and negative byte changes. Keep unrelated changes in a second category to catch accidental mixing of category and volume totals.

The first 100k pair differed by 44 percent on initial scan. Four alternating pairs brought the median difference down to 4.4 percent. Retain the first pair and order details. A repeat with a different order is more informative than discarding cold samples. Capture whether an actual scroll succeeded while the worker was active.

## Beta 8 handoff · agent-stack

The release script also creates a validation commit. Match the release tag to the tested source commit and the hosted job to the validation commit. Check both archive bytes and the published checksum before replacing review links. Keep dated evidence sections outside substitutions. Verify the active guide, each embedded role prompt and the new regression queue after writing. A local iCloud read verifies the saved note, not arrival on a second device.

### Beta 9 · selective cleanup and accessibility

- Separate the reviewed file identity, the folder that grants write access and the receipt's current keyboard row. Test same-name siblings with distinct payloads and verify restored identity after rescan. A programmatic fresh flag tests folder planning only, not a real user cancel in the system panel.
- An accessible row count can pass even when users cannot navigate the results. A SwiftUI outline list rejected a direct moveDown selector in the test harness. Send window-local arrow events and inspect selected indexes separately from accessible labels and real VoiceOver speech.
- Merge follow-up reports by build and lane. A successful repeat can close a narrow observation without rating a broader check. Keep independent scores and engineering evidence separate.

### Expanded Beta 9 · comparison and payment testing

- Bind a duplicate recommendation to both identities. Preserve the keeper through retry, check both files before execution and compare the streams again. Test equal lengths with unequal contents and replace the keeper after selection. Byte equality says nothing about actual free space.
- Bound native inventory transfers inside one directory. Paging by directory alone still sends an entire large folder. The 1,025-file case checks 512, 512 and 1 unique paths.
- Standalone StoreKitTest initialization aborted in XCTestLibrary on the development Mac and surfaced a crash dialog. Linking XCTest alone did not solve this. Use an isolated XCTest target and disposable runner from the outset. Keep test prices and product simulations separate from production approval.
- Running native builds alongside Rust documentation tests sharing the same output directory produced E0460. Sequential verification passed. Check both exit codes and final scenario markers.
- Give independent experiments their own named workflow and validation branch. Bundling an unrelated failing StoreKit job with recovery generated misleading Trash failure alerts. Keep failure reporting enabled. Confirm the final run of each workflow on the same revision, including executed test counts.
- For StoreKit use an app-hosted XCTest and match the framework architecture. The package-only transaction returned notEntitled, and Intel Xcode 16.4 reported an arm64e-only StoreKitTest framework. The Apple Silicon hosted test passed. A test host does not verify purchase UI or live configuration.

### Beta 9 release verification

- Distinguish failed assertions from an unassigned hosted runner. Inspect job steps and annotations. Retry only the unexecuted job and check the final attempt for test output. Local actionlint cannot detect forced action runtime migrations. Read the CI annotations too.
- Pair benchmarks in both orders, label by role and record actual commit IDs. The inherited comparison script printed stale version labels. Check argument order before publishing numbers. A faster warm run alone would have hidden a slower average refresh.
- Check archive identity at the draft and public URLs. Validate Safari quarantine and Finder first open separately from launching with a Demo argument. Pin the hash only after comparing the public bytes.

### Beta 10 · comparing interface directions

- Use the same data, filters and selection across simultaneous studies. Preserve independent scroll positions when row heights differ. Inspect narrow and enlarged views separately.
- A simulation can teach the wrong storage model even when the receipt copy is correct. Reconcile Overview after moving and restoring, with Trash included in used space. Keep this invariant in browser regression coverage.

### Beta 10 native explorer, DS04 to DS06

- Count domain objects at the matching root before pagination. The same two apps can occupy many visible rows. The regression fixture puts 1,000 identical names across ten pages and verifies the first and last pages. Keep duplicate detection global to matching roots.
- A passing action and keyboard test missed a partially clipped selected file at 760 × 520. Pair a populated tray with an active inspector and a selected descendant. Moving the summary beside filters and shrinking inspected rows restored the whole row. Proposed agent-stack check: inspect the selected row boundary as well as the button bounds, and verify screenshot freshness before comparing runs.
- Keep index query timings separate from full refresh and UI responsiveness. See [native evidence](beta10-design-review.md).

### Beta 10 release verification, agent-stack proposal

- Inspect job-level runner names, step counts and annotations before diagnosing failures. GitHub marked the volume workflow failed after unassigned arm64 jobs timed out with zero steps. Retry only the unassigned job after the workflow finishes. Preserve logs by job ID before retries, as later attempts can assign new IDs to previously successful jobs.
- Keep both full-volume orders and the smaller interactive workload. Build 17 refreshed faster in both full-volume trials while its synthetic median rose by 42 ms. Record the workload and the run order next to every claim.
- Bind a staged notarized archive to the clean source SHA and its digest. Verify the draft, public bytes and hosted launch separately before handing reviewers the download. See [build 17 evidence](beta10-design-review.md).

### RC1 evidence boundaries

- Validate network denial with a negative control before exercising the UI. The process-local policy rejected a loopback bind and the native suite still reached its final marker. This cannot prove offline Gatekeeper or system-service behavior.
- Include both an unavailable leaf and a resident-looking child of a marked folder among identical fixture bytes. Assert both are indexed and unavailable, then verify the ordinary pair remains discoverable. Provider eviction remains a separate test. See [RC1 ledger](rc1-verification.md).

### Beta 11 verification

- An immediate editor test can still wait for focus. Describe the synchronization point and retain a no-wait physical keyboard scenario.
- A zero exit after discovery tests omitted the Downloads matrix twice. An explicit final marker caught it. Moving discovery to its own window with an independent fixture yielded all 12 matrix entries and both Space actions. Keep event routing independent of unrelated fixture windows.
- Plot a small storage change on a large baseline in both appearances. The first version rounded every tick to 52.5 GB. A signed change axis distinguished 250 KB intervals and preserved the exact observation on selection.

### RC preparation after build 18

- The independent run reported four misses in ten valid trials while the old editor-ready test passed. Send input before reading focus, then check the resulting string and selection. Keep physical shortcut delivery separate from programmatic navigation.
- Two identical endpoint captures exposed a false-positive chart test. Record whether the window is key, verify native hit testing and assert the selected timestamp after release. Direct delivery to a plot in an inactive window cannot establish foreground pointer routing.

### Private review delivery

- The local preview and the final stapled archive share a filename. Pin the digest of the final signing directory and verify the staged vault copy against it. Have the receiving Mac verify it again before extraction. Keep the extracted application outside synced storage.
- Review the validation branch visibility separately from release visibility. On a public repository a branch can expose candidate source even with no release asset. Keep hosted checks pending when that disclosure requires a decision.

## Build 20 verification proposals for agent-stack

- Assigning the first responder before sending Space passed in build 19 even though window traversal never reached Hide with default settings. Test entry, movement, action, focus after disappearance and reversal in the same window. Keep physical speech and Tab verification distinct.
- A period change intentionally clears comparison dates. Wait for that transition before seeding dates. With this correction the build 19 shortcut still failed on a second Right event. Run corrected fixtures against prior source before crediting a fix.
- An upgrade fixture initially rejected the expected restored Sample Mac. Check the grant flag, exact synthetic scope and scan identity separately from the absence of active cleanup.
- Hosted runner fallback is per check. An unassigned ARM job had zero steps and a capacity annotation. Intel completed synthetic comparisons and upgrade, but the image had no matching StoreKitTest slice and Metal aborted the window probe. Check framework slices and rendering capability before routing a test. Preserve successful substeps without calling the workflow green.
- The first ARM interaction job reached an exact-size precondition but lost its buffered dimensions. A test-only window independent of desktop frame clamping retained strict size assertions and passed all 12 cases. Emit actual and expected geometry on exit, and distinguish content viewport coverage from physical desktop fit.

## RC preparation after Beta 13

- A settled Overview test masked a real input race. In the foreground SwiftUI fixture the same model update, Command-6 and x in one turn edited the outgoing search while leaving Overview selected in three trials. Waiting even 10 ms hid it. Verify both destination and text, dispatch the key equivalent instead of calling the action, and record key-window state. A background process produced misleading failures even on the control sequence.
- Compare chart selection by timestamps and scan IDs. Counting visible chart marks overestimated dense series in the independent review. Test nonuniform gaps with varying totals, unchanged comparison dates and a mouse-up assertion. Report in-process hit tests separately from physical pointer and speech evidence.
- Sheet cancellation can preserve the plan yet lose keyboard re-entry. On the hosted Mac, SwiftUI focus state did not reopen Review on Space. Tracking the initiating control weakly until sheet dismissal and verifying responder identity plus actual reactivation worked. Keep the foreground probe sequential with other UI tests. A locked desktop invalidates keyboard evidence.

## 2026-12-26 | History comparison

The [History prototype](../prototype/history.html) gives the largest category, fastest growth and largest interval different values. Keeping the same snapshots across designs makes it possible to test whether a reviewer can distinguish those questions. HT01 to HT03 check the gap between Nov 14 and 17, including keyboard navigation and the full interval label. In native review, ask users which category grew most before offering any chart guidance. Browser checks do not establish native usability.

## 2026-12-26 | Native History axes and interaction testing

The initial two-scan Swift Charts capture rounded five ticks to 52.5 GB for a 1 MB change. With a spread under 1% of peak, plot change from the first scan and explicitly label that reference. The new capture distinguishes 250 KB steps. Test both absolute and relative ranges, including a 30-day fixture with two missing days. Verify chart inspection separately from editing comparison endpoints. Keep the fixtures synthetic and independent of user history.

Agent-stack proposal for chart reviews. Pair every long-series fixture with a large baseline and a tiny change. Inspect rendered labels even when the underlying arithmetic passes. Require explicit completion output from window tests.

A focused native probe reached Storage at end via AXPress. The in-process accessibility tree did not expose the Compare labels, so the probe clicked Compare and Compare full period in the fixture window and checked both stored endpoint IDs after each action. AppKit needed an active NSApplication run loop for event dispatch. The async-only probe returned zero before the completion marker. Recheck button names with VoiceOver independently.

## 2026-12-26 | Private review identity and hosted runners

Build 21 produced an ad hoc preview and a notarized ZIP with the same filename. Copy from the signing stage only. Recheck the digest after every handoff and run distribution policy checks against a fresh extraction. Vault read-back verifies local bytes only. Require the recipient to confirm sync, signature and first launch independently.

Agent-stack proposal. Record queue time separately from execution and preserve the check ID. Four successful Linux jobs did not establish that a Mac had started. A VoiceOver process or a single phrase cannot establish receipt order, focus recovery or complete speech. Keep an independent speech checklist even when the fixture exits successfully.

The Intel controls repeated two previously recorded limitations. Check the prior runner capability notes before dispatch. Intel worked for recovery, comparison and migration, while the Metal window fixture and StoreKitTest linker failed again. Keep the missing foreground marker separate from a diagnosed renderer failure. In follow-up harness changes, distinguish launch failure from missing completion and let the disposable VoiceOver availability probe run independently when the executable exists.

## 2026-12-27 | VoiceOver evidence and runner retries

[The hosted VoiceOver probe](https://github.com/connectwithprakash/diskard/actions/runs/51994747351) confirmed selection 0, 1, 0 while phrase collection produced no text. A running screen reader plus correct selection does not demonstrate speech or silence. Keep navigation, spoken output and focus restoration separate in reviewer instructions. Require a prepared listener if output is unavailable. Avoid granting extra permissions to turn missing evidence into a pass.

Read individual job IDs as matrix siblings may run while the aggregate says queued. A failed-only retry returned an empty matrix and startup failure. Specific job retries preserved the successful sibling. Use execution order and file counts with timing data. A 217 ms polling delay with a 15 ms main-timer age did not demonstrate a UI stall.

## 2026-12-27 | Promote the exact reviewed ZIP

Beta 14 used the existing notarized artifact. The usual publish script rebuilds, so its rebuild step would invalidate the private review digest. Verify the pinned source commit, compare draft and anonymous public downloads byte for byte with the reviewed ZIP and check GitHub’s asset digest. Keep the Safari quarantine and Finder welcome check separate from scripted Demo launch. Both passed on different hosts. Safari auto-expansion moved the retained ZIP to Trash on the disposable runner.

## 2026-12-27 | Agent-stack release verification and review coordination

- Prove that the review controller can interact with the foreground app and reach populated sample results before assigning multiple interactive roles. Use a separate session for blind discovery. Record one host limitation if control fails and preserve unrated checks.
- A cached AppKit view can omit the window material or sidebar. Reject incomplete captures as contrast evidence. Record activation state and color space, test opaque components separately, then verify the composited foreground window.
- Keep package acceptance, keyboard interaction and audible VoiceOver output as separate evidence. One cannot establish the other two.

## 2026-12-27 | Agent-stack proposal for native desktop reviews

On build 22, native inventory timed out and the shell reported false for Accessibility, event posting and capture. The separate Computer Use controller could still attach by absolute app path, read the UI, capture the app and drive Return and accessibility actions. Check the exact running executable and visible sample results before dispatch. Never infer another host's capability or grant permissions based on a shell probe.

A retained Demo scope opens Overview with Start scan. A fresh session uses Scan sample Mac. Record which branch ran. A preflight can itself create retained state, so use a separate profile for first-run evidence.

For agent-stack, preserve job IDs and inspect steps on each attempt. Hosted capacity cancellation had zero steps. A later macOS 15 job completed the offline suite despite a foreground failure. Test window visibility, foreground status and keyboard routing independently. Keep a failed assertion when trying alternate event delivery.

## 2026-12-27 | Agent-stack proposal for keyboard and review verification

A tool missing from a remote session is different from an inventory timeout. Check whether the native controller is actually exposed before asking it to bind by path. A verified archive without a launch counts only as distribution evidence. Keep the host report and use a new UUID when control is available.

Split a multi-step scene failure by its final recorded action. A green Settings round trip can coexist with a failed location shortcut after a sheet closes. Test the destination state after the full sequence, including a second process. Preserve failed comparisons. Avoid complex chained optional menu queries in Swift fixtures because the hosted compiler timed out on a chain accepted locally.

The second launch on macOS 26 reproduced a missing Command-W menu item seen on 15. Cross-check the command inventory against window state. The same shortcut worked in 12 trials with no direct menu entry after routing through the key Settings window. Keep the repeated launch in future release matrices. A controller restart on the review Mac also restored native tools for a new run. Preserve the original host blocker separately.

## Build 23 | Agent-stack verification proposals

- Reproduce the first user's detour with a counterexample. Here the heaviest folder lacks the heaviest file and both candidate files fall below the discovery threshold. Verify scope, identity, folder restoration and the selected plan as well as ranking.
- Measure first, middle and last pages of a large index. A first-page check alone missed the extra partition work on the middle page. Report index times separately from scan, render and interaction times.
- Pair every pinned scan with every preview in the small test datasets. Check stale IDs and pin restoration independently of native hover delivery. Keep pointer and speech evidence separate from model tests.

## Build 23 review follow-up | Agent-stack verification proposals

- Match reports by campaign UUID and verify linked file digests before triage. Keep later fixture evidence separate from independent reviewer scores.
- Mirror the order of a benchmark pair on each machine. Consecutive runs of the same build differed by over ten seconds. Record elapsed time, CPU, file counts and event gaps together before attributing a slow run to new code.
- Verify that the checkout contains the baseline commit. Extract into a temporary file before replacing test inputs and restore them on exit. A failed git show with direct redirection can empty the file and conceal the setup failure.
- After menu tracking, verify which window has focus before sending Close. A second blind Close can quit the app and erase the evidence.
- Run socket sampling outside the timing trials and calibrate it against a known loopback listener. Record the observation window. Samples can miss short connections.
- Pair foreground checks with immediate navigation during view replacement. A blanket key-window requirement passed twice in the foreground yet broke the earlier Overview transition in a network-denied window on two systems. Preserve separate coverage for both paths.

## Build 24 | Agent-stack verification proposals

- Wait for an observable result count before taking an asynchronous screenshot. An empty spinner can coexist with passing data assertions.
- Share the plot inset with the input fixture, then independently derive the expected position from timestamps. Both OS versions caught the stale 12 point constant at the same late point in the 20-point chart.
- Keep the notarization submission ZIP outside the review folder. Copy exactly one verified filename and its checksum, then verify the extracted copy. Pin the digest whenever private iterations share a build number.
- Distinguish a process launch, an active window, and a frontmost Finder launch. Count only the fixture PID's windows. Record explicit activation separately.
- A missing default-branch document can coexist with a usable public permalink. Verify anonymous access and compare the raw bytes before relying on it.

## Independent review handoff

- Check the generic coordinator, role briefs and testing guide for old download instructions even when the versioned coordinator is correct. Verify the staged digest and one assignment per role after copying. Local vault reads do not prove remote sync.
- Distinguish a carried-over successful matrix leg from a newly executed one. A failed run with zero steps on the other leg adds no product evidence.

## Build 24 independent review | Agent-stack proposals

- Resolve interrupted and resumed reports by UUID and role. A resumed lead can supersede a summary while retaining earlier evidence. Count roles separately from files.
- Test dense timestamps as well as evenly spaced samples. A correct nearest-point calculation cannot make scans sharing one pixel individually clickable. Provide an exact selection alternative.
- Include a flat series in every chart review. A 0.5 byte automatic tick exposed duplicate rounded labels despite valid underlying measurements.
- Keep a speech probe warning open even when its containing job passes. Verify the emitted evidence separately.

## Build 25 | Agent-stack verification proposals

- Observe the exact launch path at several times before activating an app. A delayed sample missed the original welcome window. New isolated hosts kept it active for all 15 checks between three and ten seconds. Preserve conflicting observations for an independent Finder test.
- Calibrate socket sampling with an open loopback listener in the observer, then scope collection to the launched process. Capture only counts. Document sampling limits and keep observer timing separate from throughput benchmarks.
- Label missing process-energy counters as unavailable. Startup measurements from a different machine cannot substitute for energy during a real scan.
- Pin the review archive filename and checksum in the coordinator. Keep broad checks as controls and prioritize the changes that motivated the candidate. Preserve the prior role prompts separately.

## Product audit after private build 25

- Follow the same item through every entry point. Start in both orders, including staging before duplicate discovery. Check the keeper stored in the plan, inspector warning, toggle availability and actual move eligibility together.
- Derive recovery text from the current receipt and action availability. Earlier restorable items can mislead a zero-move receipt. Treat unknown live outcomes separately.
- Test just below, at and above every time threshold. Chart density requires an exact timestamp alternative even after gap rendering is correct.
- Freeze both the expected inventory and the required subset. A complete matrix can otherwise silently demote a failing gate. Count formal ratings separately from evidence, record artifact identity and preserve stale rubric versions before fixing routing.
- Alternate launch order, then reverse the opening order on a second host. Compare both group medians and within-pair changes. A same-binary comparison can expose large host variance. Preserve outliers and avoid treating an unavailable energy counter as zero.

## Build 26 stabilization | Agent-stack proposals

- Reset independent ratings and story verdicts on each digest while retaining the frozen inventory, required subset and historical evidence. Record the signing source, hosted fixture differences and archive checks separately. A local readback is not independent delivery.
- A mutable runner gained 37 files between scans. Reconcile each phase against its own totals and a fixed known subset. Do not require exact equality across a changing volume.
- The same binary produced initial medians 28% apart. Keep an investigation threshold distinct from a verdict. Report outliers alongside paired changes and retain both run orders.
- Parse warnings even on successful jobs. Two green scene runs had no verified speech. Separate simulated StoreKit, source migration, disposable recovery and installed behavior in reviewer instructions.

## Build 26 review | Agent-stack proposals

- Resolve a resumed review through the final lead links, artifact digest and run UUID. Keep interrupted notes for provenance. Never count file count as reviewer count.
- Separate physical delivery, controller targeting and in-process event dispatch. A snapshot between shortcuts changes timing and may retarget the controller. Prebuild the second event and compare immediate, delayed and closing-window destinations. A missed foreground precondition supplies no shortcut verdict.
- Check a real single-byte scan, distinct from an axis tick. Fix the calendar and test a 25-hour interval crossing a missing date as well as regular intervals. Do not award speech for model assertions.

## Signed candidate verification | Agent-stack proposals

- Verify anonymous denial on a harmless draft attachment before staging authorized private artifacts. Require the actual signed ZIP digest at both ends. A draft on a public repository exposes assets to push collaborators and can be published later. Keep access tokens confined to the fetch step, never print redirected URLs, and never publish a test draft.
- Finder can relocate a quarantined app. A path-only assertion reported failure after the welcome window appeared. Verify the running bundle signature and compare its executable and Info.plist against the pinned extraction. Preserve Gatekeeper and report synthetic quarantine separately from a real browser download.
- A synchronous accessibility action can time out while a modal folder panel is already open. Check the destination before any retry. Count a refresh only when a changed fixture appears. Separate scheduling failures with zero steps from controller errors and product defects.
- Exercise each final content reader directly with a marked parent and a resident-looking leaf. Top-level eligibility checks can hide a missing guard in a secondary metadata path. Record whether the provider was real and avoid extrapolating a synthetic test to hydration behavior.
- A visible saved location proves presentation only. Add a marker while the app is closed between versions. Rescan without a new picker and require the new count to demonstrate working authorization.
- Record each recovery phase separately. A modal receipt can prevent teardown after restoration succeeds. Verify its path, dismiss it explicitly and check the restored inode, hash and bystander. When the picker has already closed, require the exact generated scope and counts before interacting.

### Build 27 verification and agent-stack proposals

- A cancelled hosted job with zero steps may have no log. Store the per-job status and attempt first. Fetch logs only for jobs that ran. Repeated requests for a missing aggregate log consumed the earlier monitor budget. Retry only unstarted jobs and keep completed evidence.
- Preserve two independent responsiveness signals. A 271 ms delay resuming a sleeping task coincided with a 28 ms worst main timer interval in the same refresh. Record the phase, progress and timer age before diagnosing a UI freeze.
- Keep signed fixture timings separate from instrumented volume results. Compare both orders and repeat within each host. Never carry an independent review score into a new build based on unchanged code alone.

### Focused independent review

- Keep the blind task separate from setup. A controller that visits History to prove it can navigate can spoil first impressions. Check launch and identity, let the discovery reviewer start, then test navigation.
- Separate a catalog of repeatable checks from the release decision. Document the risk, environment, relevant evidence and exact missing observation. Repeat affected checks and their safety controls. Reopen the broader suite when a shared dependency changes.
- Test scan accounting with known byte sizes, two names for one inode and a new marker. Verify the originals independently. One granted tree with a hard link cannot prove overlapping grant behavior.
- After separate jobs repeatedly expired without starting, a combined macOS 15 workflow ran all checks on its second attempt. Keep step-level results. A passing local StoreKit simulation does not confirm the product configured in App Store Connect.

### Release automation and agent-stack proposals

- Trace the proposed diff through the actual workspace updater. Cargo publish = false prevents a registry release but the Rust updater still changed the private bridge from 0.9.0 to 0.4.0. Model version ownership independently from workspace membership.
- Pin the action and exercise its updater against both a private-only change and a shared change. Parse a hypothetical merged title and body back into a tag in memory. Test the generated branch separately with read-only credentials, including the lockfile and package contents.

## Agent-stack candidate lessons from the coordinated 1.0 rehearsal

- Trace every filter to real producers. Synthetic recognizers can supply dates that built-in recognizers never populate. Exercise old folders containing new hidden children.
- Resolve the fixture root before testing link refusal on macOS. Keep explicit negative cases for both a linked target and a linked ancestor. Compare terminal attributes before and after cancellation in a pseudo-terminal.
- Test a one-time major bump with the pinned release library, then parse the real PR body again after editorial changes. Treat package validation, publication authorization and downstream install checks as distinct evidence.

- Inspect the Cargo package file list before a release. A clean secret scan can still leave machine paths, agent configuration and unrelated prototype assets in an archive. Use a positive list and check mandatory files.

## Private Mac candidate rehearsals

- Pin the marketing version alongside the build, digest and team. An app can pass signature checks while carrying the wrong marketing version. Use the final stapled ZIP for all remote tests. The preview ZIP may have the same name.
- Compare hosted scenario inputs with the shell dispatch guard. The mixed fixture had a working body but the shared script rejected its name. Recheck both dispatch and observed fixture results.
- Keep observations separate from job exit status. A completed VoiceOver probe can contain a timed-out Apple event. Require observed identity, focus, totals and recovery speech before rating traversal.
- Distinguish restoring bytes with a filesystem move from using Finder Put Back. Check a single selected generated path before invoking the menu. Compare inode, digest and an untouched neighbor afterward.
- StoreKitTest direct purchase injection immediately created a purchased record even with Ask to Buy enabled. For deferred flows use an isolated SKU, request a pending purchase via Product.purchase, require the pending state and then exercise approval and decline independently.
- After a receipt reveals an item in Finder, check the foreground process before sending keyboard shortcuts. Log recovery assertions and app shutdown separately. A successful file restoration can coexist with a failed test teardown.
- On both isolated Macs, Finder selected and restored the exact receipt item. Refocusing Diskard alone still left the receipt sheet open and teardown failed. Verify the receipt is present, activate Done, confirm dismissal and only then quit. Put Back was disabled in the macOS 26 fixture. Treat it as optional.

## Independent build 28 handoff and History retest

- Stage the private archive and build-specific notes before switching active Obsidian prompts. Keep original prompts, verify fresh reads and require a second digest check after sync. Local verification cannot confirm availability on the other Mac.
- A date-only lookup can pass tests that click the plot midline while missing vertically separated points in a multi-day chart. Use plot coordinates for both hover and click, including a flipped AppKit view. RC30 exercises three marks separated by seconds at one horizontal pixel. Assert the actual hit view and pinned timestamp across six rendered sizes and appearances.
- Freeze the signed review build. Track any follow-up fix on a separate branch. Never credit a running review with behavior observed only in later source tests.

### Agent-stack proposal for storage classification and release verification

On a Mac with real development workloads, an extensionless model store appeared in the tool inspector while Overview counted it as Other. Include extensionless and misleading-extension fixtures in every path classifier test. Check that ranked location counts and bytes match a query of the same scan index, including similarly named siblings. Keep coverage, file ownership and permission to remove independent. Version category history when these rules change to avoid recording a reclassification as growth.

Use the exact executable path and verify its identity when multiple development copies share a bundle identifier. Capture populated rows after data loads. A screenshot of a loading indicator only verifies the toolbar. Use a disposable generated home to verify that staging, moving and restoring are separate operations. Compare restored bytes and report changes in free space separately. Keep device paths and scan exports out of the repository.

A scoped simulator scan passed while a startup disk scan still counted runtime images as archives. The startup traversal encountered the Data volume spelling first. Exercise both roots in tests, preserve the enumerated path, and never add the results of overlapping scans. A direct folder scan alone does not establish startup disk coverage.

### Build 29 · handoff to developer tools

A first render hid the owner action below the fold. Separate location checks from consequences and keep navigation visible. Test both stages using actual controls and an existing cleanup selection. Never form shell commands by interpolating scan data. Give users a fixed inspection command and separate owner instructions. Keep demo sessions disconnected from external applications and the clipboard.

Agent-stack proposal: validate cleanup guidance against a disposable project with a retained sibling, then compare the before and after states. The Cargo dev profile fixture preserved the release binary and source. The pip fixture retained the unselected wheel. A cache command returning success on an empty directory is weak evidence. Seed a local package and verify its fate, and record a no-op prune separately from a removal.

## 2026-12-31 | Agent-stack release readiness

[Build 30 reconciliation](build30-review.md) found a safety warning tied to
one selection route. Exercise discovery before and after selection and submit
from a different screen. Invalidate comparison evidence with its scan. The
native tests cover both orders. Require independent keyboard and pointer
replays before closing interaction gaps. Count supplemental failures separately
even when the rubric has zero failures. Never promote simulated cloud checks
to real provider evidence.

## 2026-12-31 | Agent-stack test fixture drift

The build 30 scene check stopped at the sixth-category assertion and the
window test reported a missed edit. Both hardcoded Command-6 even though
shortcuts follow scan order. Derive the digit from the current fixture,
record it, and independently assert the destination and text. Ask manual
reviewers to read the advertised shortcut before replay. Preserve the
original failure and distinguish inactive-window injection from a real
foreground keyboard trial.

## 2026-12-31 | Agent-stack evidence by capability

Build 30's final lead linked twelve roles under one run despite twenty notes.
Resolve the lead links, verify each digest and retain the interrupted originals.
Check the individual job steps even when GitHub reports the workflow queued.
In [build 31 recovery](https://github.com/connectwithprakash/diskard/actions/runs/52941711231)
Intel passed the grant, recovery and restart checks before the Metal loader
asserted. Separate graphics tests from recovery and exercise the shipping
architecture on the same OS. Leave Intel rendering unverified. A green scene
workflow with a timed-out speech probe still leaves VoiceOver open.

Reverse baseline and candidate order on separate machines. Both first scans
were slower in the [build 31 comparison](build31-verification.md). Compare
task wake-up delay with main-queue timestamps before treating it as a freeze.

## 2026-12-31 | Agent-stack signed candidate verification

Build 31's [signed scan](https://github.com/connectwithprakash/diskard/actions/runs/52948006479/job/163930342133)
reported picker failure while the correct scope was visibly scanning at
80,896 entries. Model panel acceptance, active progress and completion as
separate observations. An active label alone is insufficient. Require the
expected scope, no outstanding grant and the Stop action. Keep exact final
counts and fresh marker files on every rescan. Replay the unchanged archive
after a harness correction. Preserve the original failure alongside it.

Pin the digest after stapling, compare each distribution copy and exercise
the same-named ad hoc preview as a negative control. Passing Gatekeeper
on a staged ZIP cannot establish a browser download or App Store approval.

When Finder owns focus after restoring an item, assert file identity before
attempting to dismiss the receipt. Reacquire the exact verified process by
PID, then verify the original receipt and foreground status before input.
Keep restoration and dismissal as separate test assertions.

## 2026-12-31 | Agent-stack signed Stop replay

A grouped SwiftUI form exposed “Keep scan history” as static text.
AXPress reported success on the label but the count stayed at zero.
Resolve the unique switch aligned with the label in the verified Settings
window. Assert the value before and after input and verify the count
through the app. [Both signed replays](https://github.com/connectwithprakash/diskard/actions/runs/52975351749)
observed one reading before Stop, one after and two after retry. Probe
failures and missed active windows do not justify changing production timing.

## 2026-12-31 | Agent-stack coordinated launch rehearsal

- Compare the release PR with the tip of all dependent reviews. Here the
  versions agreed while the inventory and artifact code differed. Run the
  package rehearsal on the combined tree and repeat after integration.
- A beta publisher that rebuilds cannot promote a frozen candidate. Verify
  the pinned ZIP independently, reject a modified copy and check what the
  tap uses to select the latest release before adding another stable tag.
- A socket control passed with an extra sandbox profile, but the signed
  baseline app trapped before the migration test. Normal launch passed.
  Treat that setup as inconclusive. Use a disconnected guest for offline
  evidence, keeping Gatekeeper and App Sandbox enabled.

## Agent-stack | Separate packaging evidence by channel

An unchanged Developer ID app survived a productbuild round trip with every
regular file intact even though no Store signing identities were available.
Track packaging, signing, installation and channel acceptance separately.
A restricted execution environment also reported an invalid signature on the
pinned ZIP. The native release host verified the same digest, signature,
staple and Gatekeeper assessment. Recheck on the intended host before
rebuilding or changing any trust settings.

## Agent-stack | Shared Match onboarding

A sibling project's GitHub secrets did not supply local signing access.
Inspect credential names and repository structure separately from successful
decryption. Use explicit Mac platform, bundle and installer certificate
settings. Avoid Match output_path for profile discovery because it also
exports private keys. Consume the installed profile path instead. A verified
Developer ID ZIP and passing synthetic profiles leave live Store signing open.

## Agent-stack | Hosted Apple release checks

Environment configuration and Apple credential readiness are separate.
Verify reviewer IDs and branch policies after creation. A sibling repository
can supply the Match storage URL and Apple identifiers without giving access
to its secrets. Keep the manual workflow off release triggers and run its
negative controls on review branches. Pin both the QA asset and the intended
source. Compare a draft's asset identities and hashes after download because
download counters can change during verification.

## Agent-stack | Verify the credential source and the actual signing job

Check the project's signing wrapper as well as Fastlane. The wrapper
looked for a generic password while Match used an Internet password
keyed by the repository URL. Neither entry was present. Successful
release automation skipped TestFlight, so it provided no evidence of
Apple authentication. Keep metadata checks separate from signing results.

## Agent-stack | Isolate signing storage

Check the storage default branch against every Match lane. A new repository
used main while the previous configuration assumed master. Keep the URL
guard in the lane and a separate deploy key per environment. Verify the
write flag on the storage repository independently of secret presence.
