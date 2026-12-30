# Proposed release plan through v1.0

**Keep the first public Mac release focused on understanding storage and safely removing selected items.** Prove the distribution constraints before building the full native interface.

| Milestone | User outcome | Included [stories](backlog.md) | Required evidence to exit |
| --- | --- | --- | --- |
| v0.3 | I can trust the scope and numbers of a scan. | A01 to A06 | A sandboxed test build reads an authorized fixture, reports gaps and demonstrates Trash and recovery on disposable data. Engine accounting and CLI regressions pass. |
| v0.4 | I can open the native app and understand my disk. | B01 to B07 | Fresh launch, denial, cancellation, retry and completed overview work with a real read-only scan. |
| v0.4.1 | I can return to Overview and inspect category totals. | B08 to B11 | [Returning users and category navigation](v0.4.1.md) covers saved summaries, grouped skips and the first level of detail. |
| v0.5 | I can find and distinguish individual items. | C01 to C08 | Find one of two matching names, inspect its path and return without losing context. No mutation controls enabled. |
| v0.6 | I can build and revise an exact plan. | D01 to D07 | A multi-category dry run reconciles to unique eligible items. Cancel, clear and stale review leave the fixture unchanged. |
| v0.7 | I can move reviewed items to Trash and check the outcome. | E01 to E07 | Isolated native tests verify recovery, partial failures and unchanged unselected files. No permanent fallback. |
| v0.8 | I can understand System Data and project artifacts. | F01 to F07 | Mixed developer and personal fixtures show ownership, rebuild cost, inaccessible areas and locked items. Every new eligible type passes the v0.7 suite. |
| v0.9 | I can explain changes over time and control local data. | G01 to G06 | Beta users compare compatible snapshots, reject incompatible comparisons and erase history offline. Feature freeze follows. |
| v1.0 | I can install, use and update the free Mac app. | H01 to H07 | Release candidate passes all earlier gates, usability and accessibility checks, store review and an installation from the free listing. |

These numbers sequence product milestones. They do not retag the [Rust release](../CHANGELOG.md), require eight public App Store submissions or promise calendar dates. Use internal builds through v0.8 and a beta for v0.9. Keep app and crate version changes independent unless a release explicitly coordinates them.

The [1.0 launch](v1.0.md) coordinates the CLI, TUI, Rust libraries and Mac app. Hold publication until each surface has release evidence.

## Milestone evidence

[v0.3 local validation](v0.3.md) covers A01 through A06 on one Apple silicon Mac. Continue to B01 with explicit access and read-only results.

## Dependencies and scope limits

| Milestone | Start when | Limit and fallback |
| --- | --- | --- |
| v0.3 | Existing CLI tests and a disposable Mac fixture are available. | Test actual app permissions and a minimal Rust bridge. Record supported OS versions, device architectures and accessible locations. If broad access fails, use explicit folder grants. If even authorized Trash fails, pause the cleanup promise and revisit scope. |
| v0.4 | A01 to A06 pass. | Prefer SwiftUI and the existing Rust engine. Choose the binding after testing progress, cancellation and errors. No mandatory full-disk grant. Show capacity and categories without invented history. |
| v0.5 | Native scan produces stable identifiers and scope. | Include category and folder navigation, search, filters, preview and Finder handoff. Unsupported previews show metadata. Use the list and ring. Defer a separate treemap. |
| v0.6 | Explorer can resolve and distinguish targets. | Start with reviewed local files such as downloaded installers. All planning is read-only. Validate the multi-category flow with synthetic candidates if access is restricted. |
| v0.7 | Review and identity checks pass. | Restrict writes to validated local items. Verify recovery through Trash before considering an in-app restore action. |
| v0.8 | Safe execution is proven for the initial set. | Prioritize Xcode build outputs and package caches. Surface other tools read-only when confidently identified. Unknown ownership stays locked. |
| v0.9 | Category identities and permission scope are stable. | Manual scans by default. Beta 9 adds optional scheduled refresh while Overview is open. Require opt-in for local aggregate snapshots. Decide payment feasibility here. A delayed tip option never blocks free distribution. |
| v1.0 | Beta findings are triaged and feature scope is frozen. | Fix defects, validate clean installation and upgrade, publish support and privacy information. An approved build awaiting publication is a release candidate. |

## Release discipline

1. Before starting a milestone, attach each story ID to a test or a reproducible manual check. Record fixture, expected result and failure path. Run relevant earlier gates on every change.
2. At exit, record the build, OS, scope, observed results, remaining risks and evidence links. Passing prototype tests support design decisions only. Keep an open gate open when native evidence is missing.
3. Treat unintended mutation, misleading success, privacy leaks, inaccessible essential actions and failure to recover a supported test item as blockers. Disable the affected action until the gate passes. Keep the last verified build available for testing.
4. New requests default to the later list. To change the baseline, record the user problem, evidence, affected story IDs, displaced work and revised exit test. Get product agreement on a changed release promise. Safety corrections can interrupt any milestone.

## Expanded release gates

Beta 9 (build 16) targets UC01-04, EX01-05 and H07. Explicit content comparison adds I/O, so require opt-in and cancellation. Schedules operate while open to avoid a privileged helper. Store availability never gates cleanup.

Beta 10 freezes features and closes review, accessibility, onboarding, performance and consistency gaps. RC1 repeats all gates on the signed candidate before free v1.0 distribution.

## Explicitly deferred

| Candidate | Revisit when |
| --- | --- |
| Login helper and unattended scans after quit | Users return for history and background costs are measured. |
| Target-space plans, bulk selection and custom cleanup rules | People can reliably predict what an individual plan will change. |
| Application removal and direct Docker or model management | Each has an independently verified ownership and recovery model. |
| External volumes, cloud eviction and alternate distribution | Access, synchronization and recovery are tested separately. |
| Dedicated AI model browser and extra ecosystem recognizers | Usability evidence identifies a gap in the list and existing categories. |

The only optional release item is H07. If purchase handling is unresolved, omit the tip control and record the deferral. The free product remains complete.

[RC1 verification ledger and controlled handoff](rc1-verification.md)

Beta 11 extends the freeze for build 17 review remediation and History refinement. A timeline first delays the net answer. A category list first obscures measurement dates. Choose a comparison summary, selectable observations and ranked category changes. Keep the existing retention and scope rules. Reassess RC1 after independent retest.

Before v1.0, extend B09, F04 and D01 with location breakdowns and bounded cache selection. Managed installations and shared models remain inspection only. Compare category history across the classification change with care.

Build 29 adds owner-specific guidance to Developer tools. Keep writes within the existing reviewed cleanup rules. Owners manage their own shared resources. Verify with disposable targets and keep this candidate private.

Build 30 preserves build 29 and targets known duplicate conflicts, retry clarity and cloud test coverage before release. The plan protects known comparisons without automatically reading unrelated files. A Demo pass cannot close live provider or accessibility gates.
