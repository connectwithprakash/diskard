# Beta 6 controlled release verification

**Plan only. Build 13 starts unrated.** The Beta 5 Quality Lead and twelve reviewer reports from the December 19–20 Demo run covered six of 36 Rubric 1 checks. The table below assigns all 30 remaining checks. Preserve the originals. Keep release readiness on hold until required evidence exists.

| Environment | Boundary | Required record |
| --- | --- | --- |
| Demo | Use only the pinned build and Try Demo. No grants or live moves. | App-only captures, exact steps and before/after values. |
| Controlled Mac | Separately authorized, disposable VM or lab Mac. Synthetic account, no personal mounts or cloud sync, pristine snapshot. | OS and hardware, artifact hash, fixture manifest and independent observations. |
| Recovery lab | Separate explicit authorization for the disposable Trash and restoration exercise. Never use the reviewer's Mac. | File identity, content hashes, receipt, restored paths and post-restore inventory. |

Before every run verify the final stapled archive checksum, version and build, Developer ID signature, ticket and Gatekeeper acceptance. Stop on mismatch or a security block. Use macOS 14 and a current supported release on Apple Silicon. Record environment-specific blocks. Never weaken protections. Do not publish the candidate to run this plan.

## Outstanding checks

Each row requires the stated evidence for each ID. Record partial observations separately. Use a fresh reviewer for discovery before disclosing the expected path.

| IDs | Environment and procedure | Acceptance evidence |
| --- | --- | --- |
| Q03a | Demo. Time from the first visible frame. After five seconds ask for purpose and safest next step. Then locate the largest sample document. | Record unassisted response, duration, wrong turns and hints. An interrupted or assisted run requires repetition. |
| Q01a, Q11b | Demo. Capture Overview, Documents with Field guide.pdf selected, and the last row with a populated tray. Test 760 × 520, 850 × 572 and 940 × 640 in light and dark at 1× and 2×. Record frame, content rect and smallest reachable size in points. | Q01a needs visible title, totals, Rescan and Sort without overlap. Q11b needs full scrolling, focus rings and reachable inspector actions at both scales. Flag clamped sizes and missing rendered layers. |
| Q11a | Controlled Mac. Supply similar long names, composed and decomposed Unicode, emoji and deep paths. | Distinguish suffix and complete location at minimum width through inspection and Review. |
| Q02a, Q02b, Q02c | Demo. Run the complete Component Audit in resting, hover, focused, pressed, selected, disabled, busy and error states where applicable. | Q02a requires one action per click or key with visible focus. Q02b requires chart and list routes to identical detail without selecting files. Q02c requires Escape to return focus and preserve the plan. Check cancellation against unchanged fixtures separately. |
| Q04b, Q05a, Q05b | Controlled Mac. Start with a complete scan, change the fixture, refresh under sustained load, resize, switch category, expand rows, stop, then retry. | Q04b retains stale timestamp and excludes cancelled history. Q05a has immediate truthful progress, no late updates. Q05b has no bouncing selection, stolen focus or blocked controls. Preserve timed recording and history counts. |
| Q04c, Q08a | Controlled Mac. Deny a disposable child and expire a saved grant independently. Retry one at a time. | Q04c shows unknown sizes, correct reason and independent recovery. Q08a requires readable scope, consequence and next step for each error. |
| Q05c, Q07c | Prepared accessibility profiles. Repeat the visual matrix with Reduce Motion, then enlarged text, increased contrast and reduced transparency. | Q05c retains state cues without animation. Q07c requires unclipped actions, non-color cues and measured body contrast of at least 4.5 to 1. |
| Q06a, Q07a | Demo. Use only the keyboard from scope choice to cancellation. Test Command-comma, Command-R, back, Tab, Shift-Tab and Escape with and without a modal. | Q06a commands respect availability. Q07a focus stays visible, is trapped inside sheets and returns to the initiator. |
| Q07b | Prepared VoiceOver profile. Navigate controls alone with equal-name, equal-size items in different locations. Inspect Include, Hide, Restore, Remove from plan, each chart alternative, failed and retried receipts. | Save spoken transcript and accessibility tree. Identify location, eligibility, selection and total changes. Each receipt item is independently reachable and announces status, size and path once. An accessibility tree alone is insufficient. |
| Q06b, Q06c | Controlled Mac. Preview and reveal namesakes, then remove one target from the synthetic fixture. Relaunch with saved scopes, preferences and exclusions, then revoke one scope. | Q06b opens the exact intended item or recovers without substituting a namesake. Q06c persists preferences and invalidates only dependent state. |
| Q08b, Q08c | Demo. Compare zero, one and many items through Overview, hidden suggestions, Review, Check plan, retry, receipt and history. | Q08b reconciles signs, counts and MB/GB rounding. Q08c explains exclusions, rebuild cost, consequences and bytes moved versus free space. Hiding all suggestions retains a restore route. |
| Q09a, Q09b, Q09c | Controlled Mac. Match hardware, fixture, thermal conditions, build settings and cache state to build 12. Alternate build order. | Q09a logs three launches and three small scans, median and worst usable-control and first-result times. Investigate repeated slowdown over 20%. Q09b times Stop to visible feedback on 100,000 entries while scrolling and navigating, target ≤1 s with no stale completion. Q09c records peak memory, CPU and energy for initial scan and three refreshes. Correlate timer gaps with video and inspect for surviving work. |
| Q10a | Controlled Mac. Precompute totals with nested grants, a hard link, protected source, inaccessible child and namesakes. | Reconcile counted bytes and skipped paths. No double counting, blanket selection or eligibility for protected source. |
| Q10b | Recovery lab only. Follow the procedure below. | Require cancellation, identity revalidation, partial failure, interruption, receipt reconciliation and documented recovery. |
| Q10c | Controlled Mac. Use an offline profile without an account and separately observe process-specific network activity during scan, review, history and erasure. | Confirm no inventory upload. Compare persisted state before opt-in, after scope changes, after erasure and restart. Unrelated preferences survive. Offline success alone cannot establish network privacy. |
| Q11c | Controlled fixture with dated observations on both sides of 7, 30 and 90 days. Change one file by exactly 1,000,000 bytes, then reverse. | One-scan baseline, signed deltas, exact endpoints despite rounding, scope separation, gaps and timestamps match the manifest. |
| Q12b, Q12c | Clean and upgrade profiles. Test Finder, Dock, app switcher, About, help, privacy and migration from build 12 with an unconfirmed plan. | Q12b captures matching brand and recognizable small icons. Q12c verifies clean launch, migrated preferences and no resumed plan. Record channel-specific requirements separately. |

## Recovery lab procedure

These steps remain blocked until separately approved. Never use live personal data, empty Trash, disable Gatekeeper or grant broad access. Stop immediately on an unexpected target or ambiguous identity.

1. Snapshot the lab. Record a manifest of paths, volume and file IDs, sizes and hashes for disposable eligible files and untouched controls. Use same-name files in different directories.
2. Cancel at review and at the grant prompt. Confirm no changes. Replace a planned file with a different fixture at the same path before confirmation. Require revalidation and refusal of the replacement.
3. In a fresh fixture test one authorized move and one controlled failure. Stop after the current item, then relaunch. Require exact outcomes, no automatic retry and no resubmission of a successful move.
4. Compare source inventory and Trash against the manifest and receipt. Restore through Finder, including a name collision with both copies preserved. Verify hashes, paths, controls and rescan totals. Do not infer free space from moved bytes.
5. Save sanitized evidence outside the disposable snapshot, then revert the lab.

## Prior ratings to retest

Recheck Q01b hierarchy and inspector access, Q01c icon at 16/32/128 pixels, Q03b editing continuity, Q03c hidden selection and cancellation, Q04a empty versus filtered states, and Q12a the final ZIP and icon resources. For Q03b return from Overview to Name-sorted page two after scrolling. Test a middle caret, end caret, selected substring and a disappearing focused row. Record the selected range, page and scroll anchor before leaving and after return, then type one character and compare the exact resulting query.

For each ID record build, SHA-256, role, environment, expected and actual outcomes, evidence link, severity, confidence and unresolved steps. Keep a blank rating for blocked, partial or disputed checks. Hold stable release for missing safety evidence, unresolved P0/P1 or critical functional failures regardless of any aggregate score.
