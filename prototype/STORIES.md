# Diskard | Selective cleanup

Overview → category → folder → item details → selection → review → simulated Trash → restore

Suggestions → item details → selection joins the same review

Closing review preserves selection. Clearing selection leaves the scan untouched. The dated scan is a snapshot. Reloading resets the demo.

| ID  | User story                                                                                     | Flow and observable acceptance criteria                                                                                                                                                                                                                          |
| --- | ---------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| S1  | As a Mac owner, I want to understand what grew so I can decide where to look.                  | Overview shows 412 GB used and 100 GB available. Switch from 30 to 7 days and growth changes from 40 to 16 GB. Open Documents from the chart or list and find 68 GB.                                                                                             |
| S2  | As someone with old downloads, I want to inspect one installer without selecting my documents. | Documents → Downloads → Installers → Docker.dmg. Show 2.1 GB, age, location and removal consequences. Searching for an absent name gives zero matches. Clearing search restores results. Sort within folders and filter by type. No folder or category checkbox. |
| S3  | As a cautious user, I want to distinguish removable caches from protected data.                | System Data → expand all. App caches total 6 GB. Inspect macOS files and the iPhone backup. Neither offers selection. Logs and caches can be individually selected.                                                                                              |
| S4  | As someone cleaning several categories, I want one editable plan.                              | Select Docker.dmg and Slack cache across categories. Review shows both and 4.1 GB. Cancel retains both. Remove the installer in review and only 2 GB remains. Clear or remove the last item and cleanup is unavailable.                                          |
| S5  | As someone worried about data loss, I want confirmation and recovery.                          | Confirm only the remaining Slack cache. It disappears from active results. The installer remains. Trash shows 2 GB and available space stays at 100 GB. Restore all returns the cache.                                                                           |
| S6  | As a developer, I want to dismiss a suggestion without deleting the item.                      | Suggested → npm cache → hide. Suggested total drops from 42 to 28 GB. The cache remains in Developer and can be suggested again. Nothing is selected automatically.                                                                                              |

## Native coverage

The [Mac backlog](../docs/backlog.md) owns release scope. S1 through S6 are browser examples. They cover only the assertions in [flows.test.cjs](flows.test.cjs).

## Development loop

For each change, write the user outcome and failure cases here first. Add a failing browser scenario with the matching ID, implement the smallest flow, then rerun all scenarios. Review the layout separately at desktop and phone widths.

Run `npm install`, `npx playwright install chromium`, then `npm test` in this directory. The prototype itself opens without a build or server.

## Native release gates

The demo uses invented data and simulated Trash. Before connecting real cleanup, test permission denial, stale or changed files, symlinks, duplicate selections, partial failures, actual recovery and free-space measurements on isolated fixtures. Finder integration and Quick Look need native tests.

## First scan prototype

B01 to B07 use simulated permissions and file metadata. Start without grants, cancel the chooser, then allow two locations. Remove one and check that only the remaining location contributes bytes. Stop before completion and retry. Deny one requested location and verify unknown size, partial scope and a recovery route. Compare the ring and list. Fail a refresh and retain the last completed timestamp. Returning to the sample cleanup demo starts a separate session.

## Beta 10 comparison

Open [the comparison](beta10.html) locally. DS01 to DS03 use one shared fictional session. Compare each screen, resize a pane, toggle appearance and try the same path in each direction. Applications are inspection only. No account, folder access or live deletion.

### History and Trends comparison

- HT01. Open [the comparison](history.html). Compare the same 30 calendar days, scope, units and net change across all three directions. Switching to seven days updates all three.
- HT02. Hover to preview, click to pin and step with arrow keys. Missing days have no samples. Interval changes spanning gaps must disclose the full interval.
- HT03. Inspect a category or event and close it without losing the comparison. Two scans must still show a useful comparison. One scan cannot imply a change. No cleanup actions or real filesystem access.
