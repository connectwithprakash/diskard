# Interaction conventions

**Inspect → select → review → confirm → verify → recover if needed.** Only confirmation can start moving items. The web prototype simulates that step in memory.

| Current state | User action or event | Next state and invariant |
| --- | --- | --- |
| No scope | Choose location or cancel | Start authorized scan or stay at the chooser. No repeated prompt. |
| Scanning | Stop or lose access | Show partial coverage and retry. No cleanup from incomplete results. |
| Browsing | Open a row, folder or chart | Inspect details or navigate. Selection stays unchanged. |
| Browsing | Check an eligible item | Plan appears. Add its identity once even if it appears in two views. |
| Planning | Change filter or category | Keep all selections and show the hidden count. |
| Planning | Clear or uncheck the last item | Return to browsing. No disk change. |
| Planning | Review | Show every selected target, including hidden items. Review is editable. |
| Reviewing | Remove a row or cancel | Recalculate immediately. Cancel returns with edits retained. Empty plan closes the sheet. |
| Reviewing | Rescan, revoke access or change target | Invalidate the reviewed plan. Identify affected rows and require a new review. |
| Reviewing | Confirm a valid plan | Freeze the exact targets and disable duplicate submission. Check each again before moving it. |
| Moving | Stop or encounter a failure | Stop pending moves on request. Preserve completed outcomes. Skip uncertain items. |
| Receipt | Retry, recover or rescan | Retry starts a new review of eligible failures. Recovery uses Trash where supported. Rescan reconciles current results. |

## Scope and selection

- Define a scan by volume, roots, exclusions, permissions, time and classification version. Completing a scan of a chosen folder is valid even if the rest of the volume is outside scope. A failure inside the requested roots makes that scan partial. Offer to narrow the scope and scan again.
- Keep view state per category during the session. Preserve query, filters, sort, expansion, scroll and focused item. On return, announce missing items and focus the nearest remaining parent. A filter changes visibility only.
- Bind a selection to the scanned directory entry and its expected identity. A second view of that entry shares the checkbox. Separate hard-linked names may refer to shared contents. Explain uncertainty, avoid duplicate savings and never silently include another name. A new file at a familiar path requires new consent.
- Hiding a suggestion affects recommendations only. If already selected, retain it in review and show that it was hidden. Changing permission invalidates affected selections. Discard pending plans on quit.

## Eligibility

| Evidence | Offer | Never do |
| --- | --- | --- |
| Recognized, inactive, rebuildable item | Suggest with rebuild or download cost and an unchecked box | Assume every file below a recognized directory is disposable |
| User-owned local document or installer | Manual selection after showing identity and consequences | Recommend solely because it is large or old |
| Protected, managed, remote-only or uncertain item | Inspect and explain the owning tool or missing evidence | Bypass the owning tool or download content to estimate cleanup |
| Missing, changed or revoked item | Identify the issue and offer rescan | Substitute a matching path or auto-confirm a changed plan |

## Keyboard and focus

| Input | Behavior |
| --- | --- |
| Tab and Shift+Tab | Follow visible controls in reading order. Keep focus inside the open sheet. |
| Arrow keys in a native tree | Move by row. Right expands and Left collapses or returns to the parent. |
| Space on a checkbox | Toggle that eligible entry only. |
| Return on a row | Open its inspector. No implicit selection. |
| Escape | Close the top sheet and restore focus. During execution expose Stop without implying undo. |
| Return in review | Activate the focused button only. Initial focus goes to Cancel. No default move shortcut. |

Announce count and estimated bytes after changes. If the focused row disappears, focus its next sibling, previous sibling or parent in that order. After confirmation, focus the receipt heading. Respect reduced motion.

## Worked example

| Action | What the user sees |
| --- | --- |
| Select Docker.dmg and Slack cache | 2 selected, 4.1 GB estimated |
| Filter to caches | 2 selected, 1 hidden, 4.1 GB estimated |
| Review and remove Docker.dmg | Slack cache only, 2 GB estimated |
| Cancel | 1 selected, no move |
| Review again and confirm | 1 item moved to Trash, 2 GB moved. Available space can still read 100 GB. |
| Instead, if Slack cache changes before confirmation | No move. Explain the change and offer a fresh scan. |

Only the simulation offers Restore all. The native release must first demonstrate recovery for each supported target. [Stories D01 through E07](backlog.md) own these checks.

In History, Option-Left and Option-Right select a measured scan by identity. The chevrons use the same ordering. Neither changes From or To. In Large files and Duplicates, Option-Down and Option-Up focus the visibility actions. Space toggles the focused action. When a row disappears, focus moves to Show hidden. Space reveals it and the arrows can reach Unhide. No system preference change is required.

### History and Trends

The period controls the chart and scan count. From and To control the headline total at To, net change, category comparison and ranked intervals. Hover previews the nearest saved point. Clicking pins the point. Compare sets both endpoints to the selected interval. Compare full period restores the range. Storage at end shows measured category shares at To. Inspect always uses a matching current scan.

Show dots for two observations. Connect consecutive calendar days within a scope only when there are more than two observations. A missing day breaks the line. The net between scans can still span that gap. Use a relative axis for spreads under 1% of peak storage to keep small differences legible.

Number shortcuts use the order shown in Overview. Command-1 through Command-9 may switch directly between storage categories. Other destinations, including History, keep their own shortcuts. A presented sheet owns keyboard interaction.

History separates bursts when a gap is at least one hour and either neighboring interval is under an hour. Preserve the daily trend for regularly spaced daily observations. Always describe gaps with a pinned observation. Choose scan pins an exact saved timestamp without changing From or To. Command-F focuses the current category search and selects its existing query.

The reviewed plan owns any retained-copy promise. A discovery match alone cannot make that promise. Identify the proposed keeper, explain conflicts, and keep removal reachable. Filtered results explain how to show hidden rows. Exact values use the same units and singular forms in visual and spoken output.

In the selection tray and inspector, Return and Space activate Review only while the button owns focus. Never assign a window-wide default shortcut to Review. Cancelling returns to its origin without advancing the plan.
