# Diskard RC1 product audit | Private build 25

**Hold.** The [original signed archive](build25-verification.md) stays pinned to db8fcf4. Corrections below exist only in subsequent source. No observed unintended move. Contradictory protection or recovery advice still matters because it changes which files someone may choose.

| Evidence stream | Scope | Decision |
| --- | --- | --- |
| Independent | 12 role reports plus one lead, same Mac and model family, sequential Demo sessions | Three passes, zero formal failures, 33 unrated. No aggregate quality score. |
| Product coverage | 60 A through H stories, including B08 through B12 | Each has an acceptance method and an associated gate. No separate signed story verdict inferred from source. |
| Release | 12 required checks plus separate terminal distribution | ZIP identity passed. Two failed expectations, six partial checks and three blocked checks. Hold until every required row passes on the candidate under consideration. |

## How to read the matrix

[Matrix](rc1-matrix.csv) · [Expected rows](rc1-expected.txt) · [Required IDs](rc1-required.txt) · [Controlled handoff](rc1-verification.md#controlled-handoff)

The independent dimension records Q01a through Q12c. Partial and untested both count as unrated. Untested means no complete verdict or mapped evidence in this lane. A story or rubric row is optional for separate scoring because the required rows collect the overlapping release decisions. Every applicable safety, privacy, accessibility and core workflow defect feeds the relevant required row. CLI packaging belongs to a separate channel. STORE applies while the candidate offers tips.

From the repository with agent-stack alongside it, run the following check. Exit 1 is the expected hold for B25. Exit 2 indicates an invalid matrix. Exit 0 only confirms recorded gate status. Review cited evidence before promotion.

```sh
python3 ../agent-stack/skills/software-development/product-quality-and-release-readiness/scripts/check_matrix.py docs/rc1-matrix.csv --candidate B25 --expected docs/rc1-expected.txt --required docs/rc1-required.txt
```

For the next archive, preserve this matrix. Pin its replacement to a new digest and revision, reset verdicts, check the scope files against the backlog and review any gate changes independently. Stop testing if identity differs, a Demo asks for access or a controlled fixture escapes its root. Never bypass Gatekeeper or use personal files.

## Independent disposition

Source of record is the private Diskard Review Monitor and the linked B25 quality lead session. All 12 linked role notes were present. Their ratings apply to the private archive only.

- Q01c icon 4/5, Q03c hidden selection identity 5/5, Q12a artifact verification 5/5. Finder foreground visibility held at 1, 3 and 10 seconds on the receiving Mac. Quarantine was absent. Repeat a genuine quarantined launch before distribution.
- RC15 passed six repeated Find trials. Four Settings rounds succeeded. The reported Command-6 conflict was withdrawn after checking category scope. Keep physical Escape and focus-ring traversal open. No shortcut remapping.
- RC16 labels passed both sizes and appearances. RC14 seven-hour break and exact selection through menu and arrows worked. Pointer hit testing can skip a middle observation sharing a pixel. Direct hits remain limited. RC21 exposes the exact alternative and fixes the shorter unmeasured interval.
- Retry contained only the failed 2 GB item after the 850 MB move. Separate receipt outcomes were reachable by arrows. Speech and Review focus remain open. RC20 removes irrelevant restore guidance for zero moves.
- Q04b was sampled with recording off. Local source with history enabled retained the original timestamp and count after Stop, ignored automatic refresh and added one point after a manual retry. Repeat on the installed candidate. Three warm 46-point trials took medians of 604 ms to observe the menu and 755 ms to observe a pin. These include automation waits and snapshots. Never substitute these values for Q09 scan or frame measurements.

## Journey audit and follow-up

The [backlog](backlog.md) repeats some DS and RC numbers. Use the milestone heading and scenario together. The following map includes the later feature and regression overlays.

| Journey | Evidence inspected | Risk and next check |
| --- | --- | --- |
| Welcome, grants, partial Overview, refresh and cancellation | A01-A05, B01-B12, DM01, RC05-08, native nested roots and stale refresh fixtures | RC19 corrects one skipped location. Exercise expired and revoked grants and stopped scans in the signed sandbox. |
| Search, Applications, Documents, preview and Reveal | C01-C08, both DS groups, RC03, RC08, RC10-11, RC15 | Recheck selected range, page and focus across return, equal names, provider eviction and Finder identity. |
| Map, large files, duplicate comparison and suggestions | EX01-04, D01-D04, DM02 | RC17 carries the staged keeper through inspection after eligibility checks. Both selection orders and deselection are covered. RC18 explains hidden-only results. RC19 names Reveal by target and reports inaccessible items. Verify actual Finder selection. |
| System Data and developer storage | F01-F07 source group reconciliation, ownership hints, project lookalikes, managed locks | Verify protected items stay inspectable without offering blanket cleanup. |
| Plan, confirmation, cancellation, Trash and restoration | D05-D07, E01-E07, UC01-04, DM03, prior isolated Trash runs | RC20 checks zero, mixed, success, earlier outstanding moves and uncertainty. Reconcile identities, bytes, untouched neighbors and actual recovery in disposable accounts. |
| History and Trends | G01-G05, HT01-03, RC04, RC09, RC12-14, RC16 | RC19 exact singular and zero units. RC21 breaks gaps of at least an hour next to a sub-hour pair. Boundary cases 3599, 3600, 3601, 16365 and 26155 seconds plus daily data. Verify repeated pin selection and scope erasure. |
| Settings, retention, schedule, privacy, tips | G06, H05, H07, EX03 and EX05 | Check local preferences, no path leakage, offline use, public policy link and authorized sandbox transactions. |
| Keyboard, assistive output and layout | H01-H03, RC01-02 and RC06-07 | Confirm visible focus and real speech independently. Check compact tray, long names, contrast and motion settings in native windows. |
| Performance, terminal use and distribution | A06, H04, H06, DIST01-03, isolated volume evidence | Validate actual signed energy and traffic, clean install and upgrade. Public delivery needs a separate channel check. |

## Local engineering checks

The RC17 test reproduced a missing keeper before the correction. Native and network-denied suites then passed, including the denial control and window exercises. The locked Rust workspace passed 59 tests. Rendered spot checks covered Overview, partial access, Applications, compact selected Documents, hidden Large files, burst and month charts. Generated content captures omit native sidebar rendering and may omit glass effects. Check those in the live app. Source evidence cannot clear a failed B25 row.

## Matched interaction evidence

[macOS 26 comparison](https://github.com/connectwithprakash/diskard/actions/runs/52148908520) used instrumented sources corresponding to builds 24 and 25. Four pairs per fixture alternated launch order. Durations include UI settling. Times below are median / worst in milliseconds.

| Workload | Build 24 | Build 25 |
| --- | --- | --- |
| Launch to ready | 658 / 1528 | 596 / 765 |
| 200 files to complete frame | 128 / 298 | 117 / 158 |
| 100,000 files, initial | 533 / 1368 | 670 / 860 |
| Refresh 1 | 434 / 610 | 415 / 442 |
| Refresh 2 | 513 / 653 | 381 / 408 |
| Refresh 3 | 432 / 1015 | 394 / 451 |
| Stop to settled frame | 97 / 114 | 89 / 102 |

Both versions scrolled while active on four of four large runs, retained stale state after cancellation and peaked at 102 MiB. Median cumulative process CPU at the last refresh was 2.93 versus 3.04 seconds including earlier work. Energy was unavailable. A separate calibrated observer detected no Internet sockets in 16 samples. Migration retained Demo history and scope without restoring or executing the unconfirmed plan.

Initial scan medians differed by 25.8%, above the investigation threshold. Paired changes were approximately -37%, +44%, +7% and +5%. The median paired change was +6%. No scanner implementation changed between the two snapshots. A repeat and same-binary controls are needed before attributing that variation to the product.

### Reversed-order follow-up

[Repeated comparison](https://github.com/connectwithprakash/diskard/actions/runs/52180354752) reversed the opening order on a new disposable macOS 26 runner. Eight pairs returned 669 / 1005 ms for build 24 and 660 / 1641 ms for build 25 initial scans. Median paired change was +13.2%. The earlier 25.8% difference in group medians did not recur. Four pairs launching the same candidate under both labels varied from -16% to +24% within pairs.

First refresh medians were 449 versus 579 ms, a 29% increase in this repeat. Second and third medians were 431 versus 507 and 496 versus 545 ms. The first experiment favored the candidate on all three refreshes. Worst candidate Stop was 139 ms, scrolling succeeded in all eight trials and peak memory was 102 MiB. Twelve additional socket samples were clear. No consistent direction across hosts. Avoid claiming an improvement or changing scanner code from this evidence. Compare the signed replacement on a controlled host with CPU and energy available.

[Corrected source on macOS 15](https://github.com/connectwithprakash/diskard/actions/runs/52149985651/job/161355657956) passed twice in foreground and completed the offline window, pointer and shortcut suite. The VoiceOver lookup timed out. A green CI job does not qualify speech.

[Corrected source on macOS 26](https://github.com/connectwithprakash/diskard/actions/runs/52149985651/job/161361983070) also completed both foreground runs and the offline window suite. Neither host verified a Demo utterance. The six revised Swift files in validation snapshot 0df35b4 match local commit 275e553. The next signed archive must be tested separately.

## Tooling evidence

Agent-stack 77fc250 adds the reusable audit, templates, gate validator and tests. The complete Python run under Homebrew Python with a temporary test home passed 1,786 tests and five collection checks. The Keychain probe stalled and was stopped, and the live role card check skipped. Strict validation of the generated plugin passed. The broader Claude module contract is still open. With CI's pinned CLI 2.1.309 the separate work-pane test lacked a ui.render implementation. The work-pane module was unchanged.
