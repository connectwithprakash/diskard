# Beta 10 design review

[Compare the three directions](../prototype/beta10.html) · [Design rules](design.md) · [Interaction conventions](interactions.md) · [DS01 to DS03](backlog.md)

## Native decision

Start with A for Applications and Documents, B for reading a plan or receipt, and C for understanding proportions in Overview. Keep one native accent and one navigation model in production. The comparison intentionally varies accent and visual density. The owner selected this combination for Beta 10.

| Task | A · Native | B · Minimal | C · Visual |
| --- | --- | --- | --- |
| Locate the largest app | Aligned values and leading disclosures make repeated comparisons easy. | Strong names and quieter dates favor reading one item. | Relative bars answer how much larger. Two displays of proportion cost vertical room. |
| Locate a particular copy | Familiar selection boxes, icons when space permits. | Less decoration leaves more room for paths. | Outlined groups make identity distinct but add visual weight. |
| Understand totals | Ring and category list give exact values. | Dominant free-space figure and a single bar. | Treemap and category list prioritize relative size. |
| Check consequences | Compact summary and plan rows. | Prominent total and full locations. | A segment per item helps explain the total, but equal segments cannot distinguish identical files. |

## Evidence and scope

The owner's Beta 9 Applications capture shows a primary Rescan, a full-width search, an extension field, separate menus, disabled Reset and two app bundles labeled as files. Both paths repeat the same root. There is no column heading to identify the date. The [native explorer](../apps/macos/Explorer.swift) and [storage tools](../apps/macos/Tools.swift) serve different tasks with different selection layouts. The [Beta 9 evidence](beta9-verification.md) keeps keyboard, performance and spoken verification separate.

The contracts below describe the studies. See the native exceptions below. The older web scenarios and shipped app remain unchanged. The comparison uses invented app icons and a six-bundle fixture totaling 14 GB, including Studio and Sketchbook. It gives more rows to judge than the original two-app screenshot. Data is synthetic throughout. Only Applications and Documents have category destinations. Other Overview categories provide scale. The page-level tabs, letter markers, simulated traffic lights and enlargement controls are for comparing designs.

## Surface and control contracts

| Surface | Primary decision and placement | Constraints and failure handling |
| --- | --- | --- |
| Welcome, title bar and sidebar | Identify Demo or live before choosing a scope. Keep the mode beside the window title even with the sidebar collapsed. Show one primary scan action on first use. | Never ask for access in Demo. Preserve the native sidebar and its keyboard shortcut when translating the studies. |
| Overview | Lead with volume capacity and unit. Keep category destinations and cleanup entry points visible. Show location, snapshot age and partial coverage before suggesting anything. | A scanned subtotal may differ from used space. Provide a labeled list alongside every chart. Never treat skipped space as removable. |
| Toolbar | Back chevron with named destination, title and count at leading edge. In native work retain a quiet trailing refresh control. Keep search below title, filters beside it and sorting in the results header. | No real scanning in this study. During a live scan, show Stop, progress and the previous timestamp. A failed refresh leaves old results labeled stale with Retry. |
| Applications | Count distinct bundles. Show icon, app name, modified date and right-aligned size. A disclosure opens the exact path and measured bundle contents. | Hide extension controls, redundant child counts and time of day here. Show full paths for namesakes. If attribution is uncertain, leave it unknown. Never infer caches, support data or uninstall eligibility from the name. |
| Documents and inspection | Filename first, folder beneath it, tabular size trailing. Selection has its own checkbox. Keep paths in review even when unambiguous. | At compact widths move date below name, then remove decorative icons. Preserve size and selection. Wrap long names. Preserve native Quick Look, Reveal, type and age filters in the full app. |
| Duplicates and suggestions | State why an item is shown. Anchor the retained path with a lock and words. Show consequences separately from estimated bytes. | The protected original has no selection control in any category. Revalidate both identities before any real move. Hide affects suggestions only. |
| Tray, review and receipt | Reserve space below scrolling results. Show count, amount and outside-view count. Review full paths and retained copy. Cancel returns to the same plan. Destructive color only at final confirmation. | No preselection. An explicit example plan is available in empty Review. Demo Trash still counts as used space. Restore returns sample files. Native failures need per-item outcomes and retry limited to failures. |
| History, settings and support | Keep previous totals scoped by volume, dates and grants. Put schedule, exclusions and voluntary tips in Settings. | Keep these outside the comparison. Previewing a schedule or a chart must never authorize cleanup. Tips must never interrupt review. |

## Shared measurements and state

- Use system type, tabular digits, left-aligned labels and right-aligned values. Browser title 22 px, 28 in B. Body 14, secondary 12 to 13. Controls about 34 high. Use 24 minimum pointer targets and visible keyboard focus. Native equivalents must respond to system text and contrast settings.
- Prefer 4, 8, 12, 16 and 24 spacing. A uses 58 px rows. B uses 67 for stacked identity. C uses compact 53 px rows plus 5 px separation to offset chart height. Let text increase height. Keep control order consistent. Use semantic surfaces in both appearances, and avoid color-only actions.
- Search applies to names and paths. Show Clear only for an active filter. Sorting changes order only. Empty search results must offer recovery. Omit irrelevant controls rather than leaving a permanent disabled row.
- The comparison owns a single screen, selection, receipt and appearance. Each category retains its query and sort. Each pane keeps independent scroll offsets. Changes are in memory and Reset returns to the initial fixture. Nothing reads or writes disk contents from the page.
- Below 1101 browser pixels scroll horizontally between panes or enlarge one. Native windows use a single direction. Test 760 × 520, 850 × 572 and 940 × 640 in SwiftUI before adopting. Do not translate three narrow columns into three native panes.

## Review script and evidence

1. Expand Studio, then search for Sketchbook. Check counts and whether the date and size columns scan naturally. Filter down to no results and clear. Return from Overview.
2. Choose Winter portfolio in Documents. Select one Field guide copy in Duplicates. Check the outside-view count, the retained copy and all paths. Cancel and verify focus and selection.
3. Simulate a move. Verify the free-space figure stays fixed. Inspect the receipt, restore and repeat in dark appearance. Compare the full-size views as well as the gallery.
4. Record which direction best supports locating, comparing and reviewing. Report the first wrong click or ambiguous label, actual dimensions and appearance. Reserve preference votes until after the tasks.

Run npm test from prototype. Eleven Chromium tests passed including DS01 to DS03 and the Demo Trash accounting regression. Automated overflow checks covered 390, 760, 850, 940, 1101, 1280 and 1440 browser widths. Local captures in target/beta10 cover five screens and expanded Applications in both appearances. These checks do not verify native hit targets, full keyboard traversal, spoken feedback, real file access, performance, increased contrast or macOS materials. Beta 10 native implementation and independent reviewers own those checks.

## Build 17 local verification

| Story | Evidence | Limits |
| --- | --- | --- |
| DS04 | Demo shows 2 apps totaling 10 GB. Studio expands to Contents. Empty search and ascending size after clearing preserve two selections. Rust covers nested helpers, namesakes, search and pagination. | Counts refer to outer .app roots with matching leaves. File size and age apply to individual contents. Mixed roots fall back to file counts. Overview counts remain scanned files. |
| DS05 | Overview has three direct destinations and bars alongside the ring. Comparison, keeper, scheduling and map checks passed. Mixed receipt rendered separate success and failure rows. Arrow selection passed with 2, 2 and 1 outcomes. | Native inspection remains the selection point. No new move controls. Recheck all three sheet entry buttons and retained paths with VoiceOver. |
| DS06 | Native window suite passed at 760 × 520, 850 × 572 and 940 × 640 in both appearances. Inspected compact Documents after correcting clipped selection, expanded and empty Applications, medium Overview, standard Applications, separate sidebar and mixed receipt. | Offscreen window snapshots omit sidebar material. Inspect live contrast, keyboard entry and spoken output independently. |

The native app uses a system window symbol so browsing results never requires opening bundles for icons. Overview keeps the ring and opens the treemap on demand. The inspector retains selection, preview and reveal to avoid additional row controls. Sort headers toggle on repeat. Search clearing and plan clearing are independent.

Run the native matrix in [design](design.md). Local artifacts under target/mac include AppsCompactDark, AppsExpandedDark, AppsEmptyDark, InspectorCompactLight and WindowMediumDark PNGs. Workspace tests passed (58), browser scenarios passed (11), formatting and strict Rust lint passed. In one debug run over 100,000 synthetic indexed leaves, pages 0 and 9 took 5.19 and 4.97 ms. This excludes scanning and rendering.

Before distribution, compare build 16 and 17 on disposable hosted Macs for startup, refresh, active scrolling, cancellation and memory. Repeat live permission, recovery and offline checks on disposable fixtures. Check onboarding and accessibility on the signed artifact and retain the [existing verification gaps](beta9-verification.md) until fresh evidence is available. This local build has no distribution signature or notarization.

## Published Beta 10, build 17

[Public prerelease](https://github.com/connectwithprakash/diskard/releases/tag/mac-v0.9.0-beta.10) from 552fb18, compared with Beta 9 at 3c0a6bb. Apple accepted the Developer ID submission. The stapled archive matched the draft and public downloads byte for byte. SHA-256 is recorded in [release.sha256](../apps/macos/release.sha256). The [hosted distribution check](https://github.com/connectwithprakash/diskard/actions/runs/50886336172) verified the public archive and launched Demo on macOS 26 using validation commit 12564d8.

| Measurement | Build 16 | Build 17 |
| --- | ---: | ---: |
| Initial scan, baseline first | 119.07 s | 72.92 s |
| Initial scan, candidate first | 83.57 s | 112.56 s |
| Refresh, baseline first | 92.13 s | 72.17 s |
| Refresh, candidate first | 86.94 s | 67.56 s |
| Peak refresh memory in the two orders | 445 / 448 MiB | 448 / 436 MiB |
| Synthetic 100k initial median | 389 ms | 475 ms |
| Synthetic 100k refresh median | 325 ms | 367 ms |
| Stop median including settling | 76 ms | 72 ms |

[Full-volume tests](https://github.com/connectwithprakash/diskard/actions/runs/50870452356) passed both orders including denied fixtures, skip reporting and pagination. Strong order effects limit initial-scan conclusions. [Interaction checks](https://github.com/connectwithprakash/diskard/actions/runs/50870452188) used four large trials per build. All active scroll checks passed. Track the 42 ms median synthetic refresh increase before RC1. Two full-volume comparisons cannot establish a general speedup.

[CI](https://github.com/connectwithprakash/diskard/actions/runs/50870452153), [grants, Trash and recovery](https://github.com/connectwithprakash/diskard/actions/runs/50870452335) on macOS 15 Intel and 26, and [StoreKit simulation](https://github.com/connectwithprakash/diskard/actions/runs/50870452886) passed. No personal cleanup or payment. Independent usability scores, VoiceOver speech, disconnected operation, genuine cloud placeholders, macOS 14 and production purchases remain unverified for this build.

[Fresh Safari download and Finder launch](https://github.com/connectwithprakash/diskard/actions/runs/50886342622) passed on a separate macOS 26 runner. The welcome window offered Try Demo. The synced review coordinator points to the build 17 ZIP and DS04 through DS06.
