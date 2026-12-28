# Diskard design principles

These targets apply to the web prototype and future Mac app. See [browser examples](../prototype/STORIES.md) for current coverage and [native stories](backlog.md) for acceptance criteria.

| User question | Surface | Decision |
| --- | --- | --- |
| Where did my space go? | Overview | Lead with available space and a labeled category list. Use the ring for proportions and history for change. |
| What is this? | Category, folder, item | Preserve location and show size, age, ownership when known, and the effect of removal. |
| What should I keep? | Suggestions and selection | Explain each recommendation. Start with nothing selected. |
| What will happen? | Review | Show the exact items, consequences and total. Allow removal and cancellation. |
| What changed? | Receipt | Separate moved, skipped, failed and verified free-space changes. Offer recovery where supported. |

## Interaction rules

1. **Exploring never selects.** Clicking a chart, row or disclosure opens details. A checkbox changes selection. No category-wide cleanup. Any future group action must enumerate eligible items and explain exclusions first.
2. **Preserve context.** Keep selections across categories and filters. Count hidden selections in the persistent total. Review always shows the entire plan. Cancel preserves it. Clear changes only selection. Going back should restore scroll, filters, expansion and keyboard focus.
3. **Make uncertainty visible.** Label estimates, scan time and incomplete access. Inaccessible and unknown sizes are not zero. A folder total alone cannot establish that its contents are removable. Avoid promising parity with Apple's System Data.
4. **Keep the consequence next to the action.** Explain rebuild time, downloads or possible personal data loss. Give locked items a reason and a supported next step when known. Use “Move to Trash” for that action and “Simulate” in the demo. Keep contribution requests outside decisions about files.
5. **Make the safe path easy to reverse.** Revalidate changed items before native cleanup. Skip missing or newly protected files. Keep failed items available for review. Never equate bytes moved to Trash with bytes freed.

## Visual and accessibility conventions

- Keep the native list as the primary control. Charts supplement it. Provide an equivalent keyboard-accessible path and text values for every chart action.
- Reuse the existing surface, ink, muted, divider and accent variables in [style.css](../prototype/style.css). Use the shared category mapping in [shared.js](../prototype/shared.js). Category color identifies content, never risk. Pair icons and color with words.
- Use one clear primary action per decision. Keep totals aligned with consistent units and tabular numbers. Preserve distinguishing filename suffixes and make full paths accessible.
- Prefer native controls and system typography. Check light and dark appearance, keyboard-only use, visible focus, screen reader labels, long filenames, enlarged text and narrow windows. A sticky selection bar must never obscure the last item.

## Before adding a screen

Write the story and the failure case. Map entry, action, cancellation, recovery and return. Reuse an existing pattern or record why it fails here. Specify the visible result in each applicable state.

| State | Expected behavior |
| --- | --- |
| Scanning or cancelled | Identify partial results and allow retry. |
| Empty or filtered out | Distinguish no items from no matches. Offer to clear filters. |
| Access denied | Explain missing scope. Keep accessible results usable. |
| Selection changed on disk | Show what changed and require fresh review of affected items. |
| Partial completion | Identify successes and failures separately. Retry only eligible failures. |

Automate behavioral assertions. Separately inspect the rendered states. Record gaps explicitly. A passing browser test cannot verify native permissions or recovery.

## Design system

Use these as target values for future screens. The [prototype stylesheet](../prototype/explorer.css) is a reference implementation with some one-off measurements. Native controls should honor the user's system preferences. Translate the visual roles into platform styles rather than copying CSS dimensions blindly.

### Color roles

| Role | CSS variable | Light | Dark | Use |
| --- | --- | --- | --- | --- |
| Canvas | --bg | #eff2f8 | #10131b | Behind the window |
| Content | --sheet | #ffffff | #202431 | Main pane and sheets |
| Secondary surface | --soft | #f6f8fc | #292e3c | Sidebar and toolbars |
| Primary text | --ink | #171c29 | #f6f8ff | File names, totals and actions |
| Supporting text | --muted | #616b80 | #adb7cc | Paths and units |
| Separator | --line | #e6e9ef | #373c49 | Decorative dividers only |
| Accent | --blue | #205ee9 | #90b5ff | Links, focus and selection labels |
| Selected surface | --tint | #eef4ff | #263655 | Checked rows with visible checkmarks |

Use the category colors from [shared.js](../prototype/shared.js) consistently in the ring, icons and legend. Pair warning text with a caution symbol, locked items with a lock and a reason, and failures with a named retry action. Reserve destructive styling for the final consequential action. Test normal text at 4.5 to 1 contrast and essential controls and focus at 3 to 1 or better. Use system overrides for increased contrast and reduced motion.

### Type, spacing and layout

| Role | Web starting size and weight | Example |
| --- | --- | --- |
| Capacity | 32 px, 600 | 100 GB available |
| Screen title | 28 px, 600 | Documents |
| Sheet title | 21 px, 600 | Review cleanup |
| Section | 16 px, 600 | Storage growth |
| Body and rows | 14 px, 400 | Docker.dmg |
| Supporting | 13 px, 400 | Modified 71 days ago |

Use the system family and tabular digits. Use spacing steps of 4, 8, 12, 16, 24 and 32 px for related labels through section margins. Start with 8 px corner radii for controls and 12 px for grouped content. Preserve visible keyboard focus and an activation area of at least 24 by 24 px for web controls.

- Wide windows above 1020 px use a sidebar near 200 px, a single capacity summary and two columns for categories and growth.
- From 821 through 1020 px, stack growth below categories. Below 821 px, collapse navigation into reachable categories. At 540 px and below, stack the summary and wrap the selection tray. Narrow web widths stress-test layout. They do not imply a mobile app.
- Right-align sizes. Use decimal GB in the Mac UI, compute from unrounded bytes, and round only for display. Show smaller units for small values. Distinguish zero, unavailable and estimates. Show exact bytes and absolute dates in details. Never sum rounded labels.

### Component contracts

| Component | Always visible | Variation and fallback |
| --- | --- | --- |
| Scope header | Volume, time, completeness | Partial scan links to skipped locations. A stale result retains its timestamp. |
| Ring and list | Labeled category values and available capacity | Both open the same category. Omit a misleading ring when values overlap or exceed the known total. |
| Growth view | Interval, dates, direction and amount | With insufficient history, explain what a second scan enables. |
| Folder row | Disclosure, label, count and size | Filtered totals say “matching”. No selection checkbox. |
| Item row | Identity, size, checkbox or lock | Distinguish same names by parent. Expose the full name on focus. |
| Inspector | Path, evidence, consequence and action | Unknown or managed items explain their lock. |
| Selection tray | Count, size estimate, hidden count, Clear and Review | Stay visible without covering content. Remove when empty. |
| Review sheet | Exact items, reasons, total and Cancel | Stale items block confirmation until resolved. Allow individual removal. |
| Receipt | Moved, skipped, failed, remaining and available space | Include the time measured and recovery route. Never hide failures in a transient notification. |

For event behavior see [interaction conventions](interactions.md). For native sign-off see [H01 through H06](backlog.md).

## Native navigation after v0.4.1

Use a resizable, collapsible sidebar. Show Overview plus categories from the current snapshot, with the same order, symbols and colors as the Overview rows. Keep the startup disk name and free space above Settings. The Overview header identifies the actual scan scope. A first scan has no category rows until data exists.

Keep navigation available during refresh. Label the earlier snapshot and retain the category the user is viewing unless it disappears. Settings (Command-comma) owns Storage Access, launch preferences and project support. Disable only controls that would alter the active scan scope. Command-O remains a shortcut to add folders.

## Native contracts from Beta 7

The SwiftUI reference is [DesignSystem.swift](../apps/macos/DesignSystem.swift). Web pixel targets are prototype guidance. Use system fonts, native focus and button states, semantic foregrounds and the system accent. Support keyboard operation and expose state in words. Keep destructive styling for final confirmation. Use platform materials only where text remains readable.

| Surface | Placement and scale in points | Behavior at constrained sizes |
| --- | --- | --- |
| Welcome and scan | Center the choice, large primary action, supporting text below. Use the shared panel with 20 inset. | Keep the Demo and live consequences visible before entry. |
| Sidebar | 185 minimum, 215 preferred, 285 maximum. Demo Mode menu above navigation, disk and settings below. | Keep navigation scrollable. Preserve the Demo Mode window title when collapsed. |
| Detail | 20 page inset, 12 between sections, 8 between related controls. Back and title lead, receipt and scan actions trail. | Give results remaining space. Keep inspection and the selection tray outside scrolling results. |
| Capacity | Available space above used progress. Pair the 132 diameter ring with labeled rows. Share its radius with hit testing. | Prioritize visible categories above the fold. Report partial coverage explicitly. |
| Explorer | Search grows beside a 94 extension field except in Applications. Keep the clear icon inside search. Size, age and conditional Clear filters lead the second line. Sort with Name, Modified and Size headers. | Keep two stable lines to preserve editor identity. Clearing filters preserves the plan. Search clear retains focus. |
| Rows and cards | Use body for identity, secondary captions for context, trailing monospaced amounts and an 85 minimum amount column in category lists. Grouped cards use 12 inset and radius. | Preserve path disambiguation and keyboard access. Use an inspector for full text. |
| History, review and receipts | Distinguish scope, absolute change, estimates and measured results. Pair status with text. | Keep decisions and recovery reachable. Scroll long evidence, never hide failures behind transient feedback. |

Before merging a UI change, link the matching story and name deliberate exceptions. Run DISKARD_WINDOW_QA=1 bash apps/macos/build.sh --test from the repository root. Inspect Window and Inspector PNGs in target/mac at 760 × 520, 850 × 572 and 940 × 640 in light and dark with both sample scopes. Check final rows, tray, focus, and action reachability. Inspect Sidebar images separately. Native material layers may be absent from offscreen captures. Verify them in a real window before visual sign-off. Never use fixtures to certify live access, recovery or VoiceOver speech.

## Beta 10 native rules

Use A for exploration, B for review hierarchy and C for proportions. See the [decision and evidence](beta10-design-review.md). Keep dates in a 108 point column with full timestamps on hover. Use 52 point minimum rows, 44 while inspecting. Keep the amount column at 85. The 4 point bar supplements the exact value. Use the system accent for apps and the ring color for categories. Bars represent shares of matching or scanned bytes, never reclaimable space.

## Launch actions

Use LaunchAction for the primary Welcome and initial scan buttons. The active Demo capture on build 21 showed inadequate contrast on translucent blue. Use opaque blue with white text in light appearance and pale blue with black text in dark appearance. Require 4.5 to 1 for enabled labels. Preserve Return activation, press feedback and increased contrast outline. Check active and inactive windows separately.

## Folder and individual file views

Keep the folder tree as the category default. Place By folder and All files beside the extension field on the search row. All files starts in descending size order across the current scope, including files smaller than the discovery threshold. Keep active filters and staged identities. Reset paging and inspection when changing views. Restore folder order and expansion on return. Show full paths to distinguish equal names. Keep application bundles grouped.

For History, distinguish preview from pinned state. Leaving a preview restores the pinned measurement. Changing the period clears both. A narrower comparison changes From and To while chart changes remain relative to the first scan in the period.
