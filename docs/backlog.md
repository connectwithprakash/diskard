# Mac user story backlog

[Release order and dependencies](roadmap.md) · [Shared interactions](interactions.md) · [Prototype examples](../prototype/STORIES.md)

A01 through A06 passed the [local v0.3 checks](v0.3.md) within the documented scope. B01 through B07 have a [native build and verification record](v0.4.md) with UI checks still open. Later native stories remain planned. Read each outcome as “As a Mac user, I want to...” Each row gives a flow and a counterexample to test. IDs stay stable if priorities change. S1 through S6 refer to related browser scenarios, never proof of native completion.

| Verification | Evidence to attach before closing a story |
| --- | --- |
| Core | Repeatable Rust test with isolated fixtures and assertions on affected and unaffected data |
| Mac | Native integration or UI test under the intended permissions, including the failure case |
| Review | Repeatable human check with the build, setup, result and outstanding gaps |
| S-number | Related [browser test](../prototype/flows.test.cjs) for part of the interaction |

## v0.3 | Access and measurement

| ID | Outcome | Acceptance flow | Failure or boundary | Verify |
| --- | --- | --- | --- | --- |
| A01 | Choose what Diskard may inspect | Grant one test folder and enumerate its known children. | A denied sibling stays unread and the scan reports limited scope. | Mac |
| A02 | Know whether removal is reversible | In a disposable test build move one granted fixture to Trash and recover its original contents. | Revoke access and repeat. Neither the target nor neighbors change. | Mac |
| A03 | Understand storage totals | Compare volume capacity, available bytes and known file sizes against fixture values. | A sparse or shared file gets an estimate label when physical savings are unknown. | Core + Mac |
| A04 | Avoid inflated totals | Scan nested roots and aliases. Count each physical allocation only once where determinable. | A link cycle terminates and cannot lead outside granted scope. Flag uncertain sharing. | Core |
| A05 | Stop a long scan | Start a Rust scan from a minimal native surface, observe progress, cancel and start again. | Reject stale events from the first scan. Surface errors without freezing. | Mac |
| A06 | Keep terminal workflows usable | Run scan, JSON, dry run and interactive smoke checks on a temporary tree. Distinguish planned and moved bytes. | Dry run changes no paths. No claimed free-space gain without measurement. Document schema changes. | Core + Review |

## v0.4 | First run and Overview

| ID | Outcome | Acceptance flow | Failure or boundary | Verify |
| --- | --- | --- | --- | --- |
| B01 | Understand access before granting it | Launch fresh, read what stays local and choose a folder. | Cancelling opens a usable scope chooser without prompting again. | Mac |
| B02 | Manage scan locations | Add a second location, remove the first and scan only the second. | An expired grant prompts for that location alone. | Mac |
| B03 | See scan progress | Start, stop and retry a scan. Show completion time and active scope. | Cancelled results remain partial and cannot authorize cleanup. | Mac |
| B04 | See what Diskard missed | Scan a mixed readable and denied tree and retry after granting access. | Unknown size remains unknown. Accessible items remain inspectable. | Mac |
| B05 | Read capacity at a glance | Display used, available and total for one volume with labeled category sizes. | An empty authorized folder never implies an empty volume. | Mac + S1 |
| B06 | Identify a large category | Activate a ring segment or matching list row to see identical category totals. | Use keyboard and text alone to reach the same information. | Mac + S1 |
| B07 | Refresh stale information | Change a fixture and rescan. Update the timestamp and totals together. | A failed refresh retains the last completed result with a stale label. | Mac |

## v0.5 | Explorer and Documents

| ID | Outcome | Acceptance flow | Failure or boundary | Verify |
| --- | --- | --- | --- | --- |
| C01 | Trace a category into folders | Open Documents, Downloads, Installers and a single file. Collapse and reopen. | Expanding any level never selects its descendants. | Mac + S2 |
| C02 | Tell similar files apart | Inspect two identically named items by full location, size, type and modification time. | Missing metadata displays as unknown and disables unsafe actions. | Mac |
| C03 | Search within a category | Match a folder or name and show its ancestors. Clear the query to restore the tree. | Zero matches offers Clear search and retains the scan. | Mac + S2 |
| C04 | Narrow a large result | Filter by type, size and age together. Show matched count and bytes. | Clearing one filter preserves the others. Exclude unknown values from numerical matches. | Mac |
| C05 | Order files predictably | Sort siblings by size, name or age in either direction. Break ties by full path. | Sorting leaves items in their original folders. | Mac + S2 |
| C06 | Preview before deciding | Open Quick Look for a supported local document and dismiss back to its row. | Unsupported or remote content shows metadata without downloading it. | Mac |
| C07 | Verify an item in Finder | Reveal the exact inspected location. | A missing file offers refresh and never opens a namesake. | Mac |
| C08 | Resume an investigation | Filter, sort, expand, scroll, switch categories and return. Restore focus and all view settings. | If the row disappeared, focus the nearest surviving ancestor and explain why. | Mac |

## v0.6 | Suggestions and review

| ID | Outcome | Acceptance flow | Failure or boundary | Verify |
| --- | --- | --- | --- | --- |
| D01 | Understand a suggestion | Show the evidence, estimated size and consequence of rebuilding or downloading. | Personal, ambiguous and managed data never enter suggestions. No default checks. | Core + S6 |
| D02 | Dismiss an irrelevant suggestion | Hide it, rescan and restore it from exclusions. It remains browsable. | A different item at the old path does not inherit the dismissal silently. | Mac + S6 |
| D03 | Choose one eligible item | Toggle from details and verify the linked checkbox in every view. | Locked items have a reason and no selection action. | Mac + S3 |
| D04 | Assemble one plan across categories | Select 2.1 GB and 2 GB, then filter one away. Tray shows both, 4.1 GB and hidden count. | A second view of the same target never doubles the estimate. | Mac + S4 |
| D05 | Correct mistakes in review | Inspect full paths, risks and total. Remove the installer. The revised plan contains only 2 GB. | Removing the last item closes review and removes the action. | Mac + S4 |
| D06 | Leave without changing files | Cancel review to keep the plan. Clear it to remove all selections. | Closing the app discards the plan. No operation resumes on relaunch. | Mac + S4 |
| D07 | See if a plan is stale | Replace one selected file before review. Mark it unavailable and require fresh inspection. | A cancelled scan or mismatched identity blocks confirmation. Dry run leaves all bytes intact. | Core + Mac |

## v0.7 | Execution and recovery

| ID | Outcome | Acceptance flow | Failure or boundary | Verify |
| --- | --- | --- | --- | --- |
| E01 | Authorize exactly one reviewed plan | Confirm the visible count, estimated bytes and locations. Move only approved local targets. | Repeated activation runs once. No folder-wide or permanent fallback. | Mac + S5 |
| E02 | Avoid moving a changed target | Recheck identity, scope, eligibility and permissions at execution. | Replace a file with a link or rename its parent mid-operation. Skip uncertain targets and preserve substitutes. | Core + Mac |
| E03 | Understand partial completion | Allow one move and deny another. Report each outcome with a reason. | Retry requires a fresh plan for failures only. Never repeat successes. | Mac |
| E04 | Stop pending work | Stop after the first of several moves and show completed and unstarted items. | An interruption never starts pending moves automatically on relaunch. Flag uncertain outcomes for rescan. | Mac |
| E05 | Know how much space changed | Show bytes moved and a separately timestamped available-space reading. | Unchanged space, a missing reading or unrelated disk activity cannot produce a guaranteed savings claim. | Mac + S5 |
| E06 | Recover an accidental move | Locate a moved fixture in Trash and verify restored path and content through supported recovery. | An occupied destination never gets overwritten by Diskard. Explain when manual recovery is required. | Mac + Review |
| E07 | Reconcile the scan after cleanup | Rescan after a move and again after recovery. Update active results and clear completed selections. | If refresh fails, preserve the receipt and identify stale totals. | Mac |

## v0.8 | System Data and developer tools

| ID | Outcome | Acceptance flow | Failure or boundary | Verify |
| --- | --- | --- | --- | --- |
| F01 | Understand System Data | Expand accessible caches, logs, backups and protected areas. Explain classification and coverage. | Unexplained space stays unclassified. Never infer a path from a size discrepancy. | Mac + S3 |
| F02 | Know which app owns data | Inspect the source path and evidence for an app cache. | A shared or ambiguous folder is labeled unknown and locked. | Core |
| F03 | Review individual caches and logs | Select an eligible local cache entry or old log and explain rebuild or diagnostic costs. | Keep active, managed or unknown content locked even when adjacent files qualify. | Core + Mac |
| F04 | Understand protected resources | Inspect backups, snapshots and system files with a reason and a supported management route where available. | No direct move option, including via search or suggestions. | Mac + S3 |
| F05 | Find project storage | Group generated output by project and tool with a path and activity evidence. | Identical project names remain separate. Old modification time alone never establishes abandonment. | Core |
| F06 | Keep source and local changes | Review verified Xcode build outputs and package cache entries by item. Display rebuild costs. | Mixed folders, configuration, edited dependencies and source stay outside cleanup. | Core + Mac |
| F07 | Investigate large managed tools | Show recognized Docker and local model storage with ownership and inspection guidance. | No direct deletion of virtual disks, model stores, volumes or shared blobs. | Core + Review |

## v0.9 | Growth and privacy

| ID | Outcome | Acceptance flow | Failure or boundary | Verify |
| --- | --- | --- | --- | --- |
| G01 | Decide whether to keep history | Opt in and retain up to 90 days of local aggregate snapshots from completed manual scans. | With history off, save no new snapshots or file inventories. | Core + Mac |
| G02 | See what grew | Compare two compatible scans over 7, 30 or 90 days. Show actual dates, signed changes and largest increase. | With one scan show a baseline message. Never fabricate intervening observations. | Mac + S1 |
| G03 | Trust comparisons | Check volume, granted scope, completeness and classification version before computing differences. | A changed scope or partial scan explains the gap and offers a new baseline. | Core |
| G04 | Investigate a change | Open a growing category from history and inspect present-day files. | A missing category shows no current items. Historical records cannot authorize moves. | Mac |
| G05 | Remove personal history | Cancel deletion once, then confirm and relaunch. Graphs and stored aggregates are cleared. | Keep exclusions and live files untouched. Surface any deletion failure. | Mac |
| G06 | Control local settings | Review locations, exclusions, appearance and history preferences offline. Verify persistence across restart. | Removing a permission invalidates affected selections and comparisons. | Mac |

## v1.0 | Free public release

| ID | Outcome | Acceptance flow | Failure or boundary | Verify |
| --- | --- | --- | --- | --- |
| H01 | Complete cleanup by keyboard | Navigate the primary flow, dismiss sheets and return focus to the invoking control. | Focus never disappears behind the tray or escapes a modal. | Mac + Review |
| H02 | Understand results with VoiceOver | Hear item identity, eligibility, changes to totals and the final receipt. | Every chart action has a labeled alternative. Color alone conveys no decision. | Review |
| H03 | Use small windows and large text | Check both appearances with long paths, large values and enlarged text. | Preserve access to totals, final row, cancellation and full filename. | Review |
| H04 | Scan a large library responsively | Exercise 100,000 disposable entries on the baseline Mac. Record time and peak memory. Test scroll and cancellation. | Proposed target is visible cancellation feedback within one second. No blocked controls or resumed cancelled results. | Mac |
| H05 | Use the app privately for free | Complete the entire core flow offline without an account. Inspect network behavior and privacy disclosures. | No file metadata leaves the device. No paywall or support prompt interrupts review. | Review |
| H06 | Install and update confidently | Verify signed clean install, upgrade, help links and free store listing. Repeat a sample cleanup after install. | A failed migration preserves prior settings or explains recovery. Old plans never execute. | Mac + Review |
| H07 | Offer voluntary support | If enabled, open Support in Settings, see price and complete a test tip. | Cancellation, unavailable payments and failure leave all features unchanged. Optional for launch. | Review |

## Definition of done

A closed story links its passing checks, failure case and build evidence. UI changes also receive a visual and keyboard pass. A failed check reopens the affected story. Record new evidence in [learnings](learnings.md) when it changes how future work should proceed.

## v0.4.1 | Returning users and first-level inspection

| ID | Acceptance scenario | Failure case |
| --- | --- | --- |
| B08 | Reopen with a startup grant and no summary. Keep Overview, capacity and scan action at the top at 760 × 520 and 940 × 640. | Closing the picker must leave the same usable layout. |
| B09 | Open Applications from a row, segment or keyboard. Show individual bundles, paths and totals. Back restores Overview. Inspect Other by contributing folder. | Identical names in different locations stay separate. Never imply a cleanup action. |
| B10 | Opt into one local summary, reopen, refresh and stop. Retain the previous timestamp and aggregates while refreshing. | Never persist item paths or issues in the summary. Turning it off or changing scope clears it. |
| B11 | Review thousands of skips by reason and find the folder grant action. | Do not label every denial recoverable. Count all skips even when the example list is capped. |
| B12 | During a rescan, switch between Overview and available categories, open Settings and collapse or resize the sidebar. | Block changes to scan locations during the scan. Retain the selected category on completion if it still exists. Settings and navigation remain available. |

### v0.5 native regression fixtures

Run C01 to C08 against two sibling folders containing same-name documents, a nested installer, a missing row, a replacement at the same path and an unsupported file. Verify that filters and sort run across the entire scan before paging. Navigate away while a request is pending, clear a no-match search, dismiss a preview, and return after a rescan. Reject a changed file and a path with a replaced parent before either external action. Never open a remote placeholder. Check that closing the scope drops all detail state.

C08 must also retain page two and the visible row after leaving an active search field. Repeat with the sidebar focused. Dismissing Quick Look must retain the inspector actions.

For C06, reject dataless directories before enumeration and dataless path components before resolving preview metadata. Exercise legacy .icloud stubs, offline and unknown download status, nonlocal volumes and nonreadable files. Check that an already local document stays eligible.

### v0.5 memory regression

Keep C01 through C08 working with a compact in-memory index. On the same isolated Mac compare v0.5.0 with a candidate, retaining the previous index through refresh and checking both generations. Require lower first-scan and refresh peaks, unchanged marker and category accounting, stable identity checks, paging and cancellation. Do not persist file paths or discard the old view to lower the peak.

### v0.5.1 refresh timing

Measure initial scan and refresh independently on paired hosted Macs in both orders. Separate wall time from user and kernel CPU time and record progress intervals without emitting paths. End timing before validation queries. Reconcile both snapshots including the old index retained during refresh and queried after replacement. Keep cancellation checks per entry, logical size accounting, category precedence, cloud and symbolic link guards intact.

### v0.6 native acceptance fixtures

Use a private test home. D01 and D02 recognize only an exact npm SHA-512 cache layout, with recorded modification and access at least 30 days old. These timestamps are evidence, not proof of inactivity. Show at most 100 large candidates and the possible download cost. Verify hide, rescan, restore, and replacement at an excluded path. D03 allows manual inspection of a supported document, archive or installer directly in Downloads. An arbitrary Caches folder, lookalike blob, linked file, missing identity or unsupported path remains locked. D04 through D07 use sparse 2.1 GB and 2 GB fixtures. Select from different surfaces, filter and review, cancel, clear, cancel a scan, swap a file and revoke the scope. The plan is session-only and no control moves files. Recheck the selected entries before reporting a dry run. Track refresh timing on the same hosted Mac as v0.5.1.

For D01 at the minimum window size, use a readable cache title, show each size once for a single suggestion, keep the reason and cost visible, and show the exact path and modification time on expansion. The hidden list is reachable only when it contains a restorable item.

### v0.6.0 release checks

Compare refresh against v0.5.1 in both orders on identical hosted Mac image types. Measure suggestion matching without filesystem traversal and separately compare warm scans of identical synthetic npm content with matching enabled and disabled. Check top 100 ordering, both old and new index totals and that candidate checks do not change file contents.

### E01 through E07 native acceptance fixture

Use disposable signed sandbox grants on a hosted Mac. Confirm two named files once, deny or replace one, and verify the sibling and substitute survive. Stop between moves, relaunch without replay, restore the moved bytes at the original path and check collision refusal. Compare refreshed results with the receipt, including unavailable capacity and failed refresh.

### F01 through F07 native acceptance fixture

Scan mixed homes with identical Xcode project names, verified object and activity log records, unrelated source and changed build records. Compare the scoped explorer with its parent group and unchanged category totals. Exercise the same files through normal search. Check app cache hints, ambiguous owners, device backups, system files, Docker and Ollama. No inferred snapshot bytes. Verify both newly eligible types through the signed hosted Trash fixture, including stale evidence, recovery, Stop, retry and neighboring bytes.

### F01 and F05 compact window regression

At 800 by 560, expand Docker and then all groups with long paths. Keep the sidebar, filter and Overview visible. Filter two Xcode projects with the same name, inspect a locked source file and return by keyboard. Verify scoped file counts and sizes still match after grouping memory optimizations.

### G01 through G06 beta acceptance fixture

Use a disposable home and a per-test local history file. Start disabled, enable capture, then change one document and remove another category. Check actual 7, 30 and 90 day observations, the largest increase and current-only navigation. Reject partial results, changed roots, replacement directories, volume and classifier mismatches. Automatic refresh, cleanup reconciliation, cancelled work and scans spanning a privacy change cannot append history. Prune expired records, inspect persisted fields, cancel erasure, exercise a failed erase and confirm successful erasure across restart. Keep the separate launch summary, exclusions, preferences and live files intact. Verify a signed bookmark across launches.

### Beta responsiveness regression

Compare initial and refresh scans in both orders on isolated Macs. Keep the old index usable until replacement, recheck category totals and cancellation, and distinguish a late Swift task from a blocked main queue. Record elapsed time, progress and phase for long intervals without logging user paths.

While a refresh runs, publish 1,000 progress changes. The counter must receive all changes without invalidating the store observed by the sidebar and results. A scan lifecycle change must still notify the store.

### Beta 3 · Demo Mode

- DM01. Open a separate sandboxed demo without grants, network, personal bookmarks or real storage measurements. Start, stop and retry a synthetic scan. Exercise a complete sample Mac, a smaller scope, an empty folder and skipped access. Never expose a live picker.
- DM02. Inspect categories, same-name files, multi-page results, developer artifacts, simulated preview and location. Select eligible items, cancel review, check the plan and simulate Trash. Verify changed totals, receipt, partial failure, retry, restore and reset. Real Trash and Finder remain unreachable.
- DM03. Compare complete samples after adding exactly 1 MB to Notes.txt. Preserve demo preferences and history separately across relaunch. Ignore partial and automatic refreshes. Reset only the demo. Keep live filesystem, permission, energy and recovery claims out of demo scores.

### Beta 4 distribution

- DIST01. A reviewer can open build 11 without a security override. Require a timestamped Developer ID signature, hardened runtime, matching team, accepted notarization and stapled ticket. Missing credentials or a rejected submission must stop packaging.
- DIST02. A separate Mac verifies the downloaded ZIP, Gatekeeper assessment and launch in Demo Mode. Keep the previous build active until the new artifact passes. Record first-open consent separately from a security block.
- DIST03. On a fresh Mac download the public archive with Safari and open through Finder. Preserve quarantine, verify build and digest, record first-open consent, and require visible welcome controls. Fail separately on missing UI access or security blocks.

### Beta 5 review regressions
- B5A. Identify same-name and same-size items from each action alone, including review and receipt.
- B5B. Return from Overview to the same page and type immediately in the last active filter. Fall back to search for vanished rows.
- B5C. Empty results offer no unavailable cleanup. Show storage before suggestions and keep the final row scrollable above the tray.
- B5D. Separate proposed moves from recovered space and show simulated failure recovery without permission guidance.
- B5E. Distinguish unequal history endpoints even when rounded totals coincide.

### Beta 6 regression requirements
- B6A. At 760 × 520 and 940 × 640 content sizes, keep sorting separate from scan actions and the document inspector reachable with a populated tray.
- B6B. Return to a sorted filtered page with the same insertion point, selection and scroll. Never reuse a range after a query changes.
- B6C. Navigate each receipt result once by status, size and path while preserving separate Finder actions.
- B6D. Locate suggestions from the category-first summary, restore hidden suggestions, distinguish sample previews and remove from plan explicitly.

### Beta 7 · build 14 · native consistency

- DS01. As a reviewer I can identify Demo and change samples from the sidebar. Collapsing it preserves the window mode title. Live mode never offers sample actions.
- DS02. As a keyboard user I can search, narrow by extension, age and size, then see the sort direction. Reset clears criteria together and keeps sort and selection. Back restores editing range and results.
- DS03. At 760 × 520 and 940 × 640 in both appearances I can inspect Field guide.pdf, reach sample actions and review a populated tray. Check empty matches, long paths and category totals. Verify the sidebar separately if window captures omit native materials.
- DS04 (B13 DK-002). Select eld in Field notes on Name page two. Return from Overview and type x as soon as the field takes focus. Require Fix notes, including repeated immediate returns.
- DS05 (B13 UX01). At 0, 1 and 2 visited entries, require correct English number and noun without changing cancellation or snapshot behavior.

### Beta 8 · build 15 · evidence and recovery

- RC01 (DK-007). After a mixed or successful two-file move, navigate each outcome separately. Require one native row per item, with status, size and full path exactly once. Retry must expose only the failed item. Keep live recovery actions distinct.
- RC02. Use the exact Demo Mode menu label and explain how to recover when the sidebar is hidden.
- RC03. Exercise real grants, identity changes, cancellation, recovery and full-volume comparison only on disposable hosted Macs. Separate measured coverage from untested cases. Check history boundaries and ambiguity with synthetic data.

### Beta 9 · build 16 · user-owned cleanup

- UC01. Inspect and select individual ordinary local files in user content folders including nested Documents, Desktop, Downloads, Music, Movies and Pictures. No implicit folder selection. A blocked file explains why and still offers appropriate inspection actions.
- UC02. Distinguish equal names by full location, preserve selection through filtering, review exact paths, cancel without moving anything and request only the relevant write access after read-only restoration.
- UC03. Recheck identity, owner, link count, residency and protected ancestors at confirmation and execution. Protect libraries, packages, cloud placeholders and system content. Restore only disposable items on isolated hosts and preserve collisions.
- UC04 (A01/D01). Tab to Cleanup outcomes and use Down, Down, Up. Show one current row and preserve its independent status, size and path. Selection must never trigger recovery or modify retry.

### Beta 9 expansion · feature freeze before Beta 10

- EX01. Start and cancel local duplicate comparison explicitly. Restrict reads to eligible files from the current scan. Compare bytes, distinguish paths, preserve a verified original through review and execution. Never count shared space as guaranteed savings.
- EX02. Find large personal files and old installers with a reason, inspect each, hide unwanted candidates and select individually. Preserve existing review and cancellation.
- EX03. Opt into daily or weekly refresh while open, see the next due time and low space state, disable it and restart. Skip busy or reviewing sessions and never move anything automatically. Keep Demo isolated.
- EX04. Explore a proportional storage map. Open each category using keyboard or pointer. Keep tiny categories accessible via the list and handle empty totals.
- EX05 / H07. Offer a voluntary consumable tip in Settings. Show the store price, handle cancellation, pending, unavailable and verified results. No purchases in Demo. All core functionality stays free offline.

### Beta 10 · compare before native migration

- DS01. Compare three visual treatments with identical item identities, units and view state. Switch appearance and enlarge a direction without losing work. At narrow widths retain usable controls.
- DS02. In Applications distinguish bundles from files. Sort, search, filter and expand a bundle. Show only attributed contents. Offer no bundle deletion. Recover from no matches and return with state intact.
- DS03. Explore Documents and Duplicates, preserve one original, select individual files, review full paths including hidden items, cancel and return, simulate moving and restore. No storage access.

### Beta 10 native adoption

- DS04. As a Mac owner I can compare apps by name, latest matching modification and measured size. Count matching outer bundles across pages and expansions, distinguish namesakes by location, and retain file counts for mixed roots. Show no extension filter here. Search, clear, filter and change sort direction without losing the plan.
- DS05. As a reviewer I can open map, large files and duplicates directly from Overview, inspect proportional sizes with exact values, and distinguish estimates, kept copies and actual outcomes. No new cleanup eligibility.
- DS06. With two items selected I can inspect Applications and Documents at 760 × 520, 850 × 572 and 940 × 640 in both appearances, retain keyboard access and recover from an empty search.

### RC1 verification

- RC01. With networking denied, complete native fixture navigation, review, cancellation and simulated recovery. Verify the denial separately and keep offline first launch as a distinct check.
- RC02. A duplicate under a placeholder-marked ancestor and a placeholder-named leaf must remain unavailable for preview and cleanup. Keep the resident control pair discoverable. Require separate provider evidence for real eviction.

### Beta 11

- B18A. Return to page two with eld selected in Field notes. Immediately typing x replaces the selection. Preserve offset and extension focus.
- B18B. Hide and unhide one named discovery with the keyboard. Preserve selection, identify the protected copy, use exact thresholds and singular labels.
- B18C. Compare same-scope scans in 7/30/90 days. Inspect an observation and the biggest category increases. Never interpolate missing measurements or project capacity.

### RC1 review corrections
- RC03. On returning from Overview to an edited category, accept the first printable key even before the editor mounts. Never forward input to another window, field or category.
- RC04. Persist a selected measurement after release, step by actual observations, distinguish the period baseline from comparison endpoints and keep gaps unmeasured.

### Build 20, build 19 review follow-up

- RC04. From each of 2, 12 and 20 measurements, one Option arrow must select the same adjacent scan as the matching button. Stop at endpoints, preserve comparison dates and skip gaps.
- Large files. Reach Hide, Show hidden and Unhide from the sheet by keyboard, including with default keyboard navigation. Keep the plan intact.
- Overview. Align category tracks with or without counts. Keep application file counts out of speech and display.
- Duplicates. Explain a protected copy in its inspector and offer Review. Remove the guidance when the plan clears.

### RC1 verification after build 20

- RC03. In a foreground window leave a selected search range on Documents page two. Switch to Overview and issue Command-6 followed by x in the same event turn. Require Documents and Fix notes. Test again after Overview has rendered. Never route a command through a sheet or another window.
- RC04. Hit every measured point after release in 2, 12 and 20 point series with differing totals, reversals and a gap. Preserve comparison dates.
- Q07a and Q06a. Check the key window and initiating focus independently. Close Settings repeatedly with Command-W and verify a subsequent category command. Check Review cancellation retains the plan without claiming focus from the sheet alone.

### Native History refinement

- HT01. Compare same-scope measured totals over 7, 30 or 90 days. Show net change and growth separately from the end-date composition.
- HT02. Leave missing calendar days disconnected. Hover previews are temporary. Click and Option-arrow inspection preserve From and To.
- HT03. Rank up to three nonzero adjacent intervals within the comparison by absolute net change. Show both dates and distinguish the leading contributor from the net. Selecting an interval opens its category comparison. A baseline permits composition only.

### Build 21 review follow-up

- RC05 (Q03a, Q07c, Q08a). Inspect active Welcome and Demo start at compact size in light and dark appearances. The default actions must be legible at 4.5 to 1 for ordinary text and remain keyboard accessible. Measure actual rendered text and fill. Record inactive windows separately. Demo identifies the sample-only scope before scanning. Live mode retains its privacy statement.
- RC06 (review readiness). After package verification confirm foreground control in Try Demo and complete a sample scan before assigning interactive reviewers. Do not silently substitute static captures for a walkthrough. Keep controls, speech and permission grants separate.

- RC07. On macOS 15 and 26, Command-W closes Settings and returns focus to the main window. Command-6 immediately opens Documents. Repeat four times and preserve Command-O for adding locations.

## Build 23

- RC08 (First-01). From Documents, switch from By folder to All files. Field guide.pdf (42.5 MB) leads the sample ranking even though a larger folder contains a smaller file. Keep filters, full paths, identity, safe inspection and plan membership. Exercise ties, pagination, sorting and empty matches. Keep Applications grouped.
- RC09 (HT01 and HT02). With history off, identify the exact recording switch and first scan action. Explain that the comparison dates control the interval while point change uses the first scan of the period.

## Post-build 23 verification

- RC10. In a focused category, Command-2 should open the second Overview category. Command-7 then Command-6 must reach both destinations without waiting for a layout. Preserve search text and selection when returning. A sheet, unrelated window or extra modifier must never switch categories.
- RC11. Return from Settings after inspecting and dismissing Window. Confirm the active window and destination before another command. Never repeat Close against ambiguous focus. Compare with clean cycles.
- RC12. With existing scans and recording off, name the switch and next action. Distinguish the History period for the current scope from the Settings count across all scopes.
- RC13. At 760 by 520, show complete date labels at both ends of the 30-day trend. Preserve measurement gaps and chart selection. Capture Applications only after both fixture bundles appear.
- RC14. A seven-hour break between bursts of scans must show no connecting line or area. Keep the gap explanation when pinned. Choose each overlapping timestamp individually without moving comparison endpoints.
- RC15. In Applications, invoke Find, enter Studio, invoke Find again and type Sketch immediately. The query must be Sketch. Preserve ordinary cursor edits and never target a field behind a sheet.
- RC16. A flat trend must show distinct whole-byte axis labels. Never round half-byte ticks into repeated measurements.

## RC1 audit corrections

- RC17. Stage a duplicate from Compare, inspect it in Documents and reopen Review. Keep the same protected path and risk. Starting in Documents must never imply protection that the plan lacks. If both copies were staged before discovery, let the user remove either selection. Clear removes every protection claim.
- RC18. Hide the final Large files or Duplicates match. Explain how to reveal it and distinguish an empty scan from filtered matches. Do not offer keyboard navigation for missing rows.
- RC19. Check zero, one and many exact bytes in pinned values and spoken points. Check one and many skipped locations. Every discovery reveal action identifies the intended path and explains an unavailable target.
- RC20. A failed or cancelled Demo run with zero moves must never suggest restoring that run, even with earlier outstanding items. Mixed and successful runs show recovery only when available. Preserve uncertain live outcomes.
- RC21. Break hour-long and longer gaps adjacent to bursts. Keep regular daily samples connected across consecutive days. Offer exact scan selection where points overlap.
- RC22 (B26 M01). From Sample Mac Overview confirm the advertised Documents shortcut. Close focused Settings once and send Command-6 without a wait, snapshot or activation. Repeat with Window menu tracking. Compare a settled main-window event and a deliberately stale Settings-targeted event separately. Never forward keys from unrelated windows or sheets. Record physical keys separately.
- RC23 (B26 RC19 and RC21). Verify a real one-byte observation, adjacent calendar dates, missing days, and ordinary hourly samples under a fixed calendar. Do not award speech from a formatted string.
- RC24 (C06, F06, EX01). Exercise the final duplicate and Xcode evidence readers directly under placeholder-marked ancestors and leaves. Reject before opening. Confirm ordinary resident controls still read and substituted links remain ineligible. Synthetic markers cannot establish real provider behavior.
- RC25. On a disposable Mac verify the exact archive, team, staple and running executable. Apply quarantine to a fresh copy for Finder and keep normal system confirmation. Separately create a Downloads scope in signed build 25, quit, replace the app at the same path and verify signed build 26 reopens that scope with no moves.
- RC26. Grant only a newly generated folder in signed build 26. Verify each refresh against a unique count and check the saved location after relaunch. Keep host permissions unchanged. Record observer limitations and distinguish the folder scan from a startup-volume scan.
- RC27. In an empty hosted account, select one generated large file by name and folder. Cancel and verify both files survive. Recheck only that item, move once, restore by identity without replacement and verify both hashes.
- RC28. Grant only a generated folder in build 25, replace at the same path with build 26, add a marker and rescan without another picker. Require the new count.
- RC29 (Q10a). On a disposable hosted Mac, grant a generated folder with two equal-sized Unicode documents in a deep path and a hard-linked source file. Verify exactly three identities and 16 bytes in the signed app with no cleanup selection. Add a marker and require exactly four files and 17 bytes. Verify original files and link identity independently.

## Coordinated 1.0 launch

- As a script author I can distinguish invalid options, incomplete scans and failed cleanup. JSON scans preserve existing keys. Unsafe age and size inputs cannot broaden cleanup.
- As a terminal user I can cancel without losing my settings, terminal state or ignored descendants. Drill-down skips symbolic links.
- As a Rust consumer I can review the stability boundary and migrate all three packages together. Rehearsing 1.0.0 must leave Mac build metadata, tags and registries untouched.

## Mac 1.0 candidate acceptance

- Verify the exact stapled build 28 on disposable Macs. Check the 1.0.0 marketing version and build separately, clean launch, upgrade and persisted grants from 27, mixed file identities, refresh and recovery. Keep private archives outside Git.
- Distinguish source tests and StoreKit simulations from live provider, purchase, accessibility and offline evidence. Hold distribution for unresolved release gates.

- RC30. In a 30-day History view, position three scans seconds apart at visibly different heights. Hover and click each visible marker and compare the exact scan ID with Choose scan. Moving away must preserve the pin. Preserve horizontal selection outside the marker hit area, keyboard traversal and comparison endpoints.

### v1.0 storage coverage follow-up

* B09. From Other, choose a ranked location, inspect its matching files and clear the location filter. Sum contributors before truncation. Keep similarly named folders distinct.
* F04. Use known model, agent, package cache and simulator paths to explain usage in Overview and Developer tools. Preserve unknown paths and protect managed content.
* D01. Stage the largest visible eligible npm suggestions for review in small batches. Hidden, stale or already selected rows must not be added. Allow individual removal and cancellation before confirmation.

### Build 29 · guided developer cleanup

* F04. Expand a recognized tool group and open a guide with the measured location, owner, scope check, consequences, and a way back to rescan. Never execute shell commands or treat a folder size as recoverable space. Offer launch only for the named Mac app. Missing apps, Demo Mode and unverified installations must fail closed.
* D01. Cache and build guides preserve the existing review plan. Rescanning requires an empty plan. No blanket removal, dynamic shell interpolation, automatic Trash moves or simulated success.

### Build 30 · reconcile the independent build 28 review

* RC17. Once Compare finds a matching pair in the current scan, staging both through any route shows both paths in Review and blocks confirmation. Either row can be removed. Clearing a plan retains scan evidence. A new index discards it. Explicit Keep still protects the retained path.
* RC20. A failed simulation routes directly to Review remaining once enabled. Preserve per-attempt totals and recovery guidance.
* RC23. Retest the same three vertically separated levels across widths and appearances. Show exact bytes for rounded comparison ties.
* RC24. Provide separate fictional local, downloaded and online-only samples. No simulated cloud selection or online-only preview. Keep real provider verification separate.

### Build 31 | Focused Review and recorded cancellation

- RC15. After cancelling Review in Documents, unmodified Return or Space on the focused Review button reopens one sheet. Neither confirms cleanup. Ignore repeats and preserve editing in search.
- RC12. Stop an active sample refresh with recording enabled after a complete scan. Keep the original snapshot and history, mark it stale and publish exactly one reading on successful retry.
- RC17. Distinguish current comparison evidence from no comparison. Never imply that all files were compared. Keep the actual count when selections are hidden.
