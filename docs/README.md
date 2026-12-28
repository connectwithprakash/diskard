# Diskard for Mac

**Help someone who is short on disk space find the cause, choose exactly what to remove and verify what changed.** Every step should work without a terminal or an account.

| Decision | Where to look |
| --- | --- |
| Can RC1 ship? | [Product audit](product-audit.md), [build 26 evidence](build26-verification.md) and [current matrix](build26-matrix.csv) |
| Which Beta 10 direction should we adopt? | [Design review](beta10-design-review.md) and [interactive comparison](../prototype/beta10.html) |
| Does this belong in the product? | Vision and boundaries below |
| Which release owns it? | [Roadmap through v1.0](roadmap.md) |
| What can the user do, including when it fails? | [Story backlog](backlog.md) |
| How should it look and behave? | [Design system](design.md) and [interaction conventions](interactions.md) |
| Which behaviors can I try now? | [Interactive prototype](../prototype/index.html) and [sample scenarios](../prototype/STORIES.md) |
| What did we learn and what might transfer? | [Project learnings](learnings.md) |

## Who we design for

| Situation | A successful session |
| --- | --- |
| A Mac owner needs room for an update. | They find an old installer, distinguish it from personal documents, review one file and learn when space becomes available. |
| Someone sees a large System Data figure. | They identify accessible contributors, see which areas Diskard could not examine and understand why a backup is locked. |
| A developer suspects old projects are filling the disk. | They find a generated build artifact, understand the rebuild cost and keep source, configuration and local changes. |
| A returning user wonders what grew. | They compare two scans of the same scope, see the largest increase and inspect the current items. |

These are intended outcomes. Validate them with people unfamiliar with the interface before calling the design successful.

## Product boundaries

- Offer a free, open-source native Mac app on the Mac App Store. Keep every feature available without payment. Optional support belongs in Settings. No ads, accounts, paid unlocks or unsolicited contribution prompts.
- Process scans locally. Never send file names, paths, contents or usage history to a service. Core flows work offline. Opening an external link or initiating a voluntary payment is a separate user action.
- Start with the internal startup volume and readable locations the user authorizes. Always distinguish whole-volume capacity from the portion Diskard examined. A smaller honest scan is useful.
- Offer item-level removal to Trash after review. Leave managed resources and uncertain targets inspectable. Exclude permanent deletion, emptying Trash, broad directory cleanup and automatic deletion from the Mac app.
- Keep the existing CLI and terminal UI usable. Shared engine changes need compatibility checks. Their existing permanent mode is outside the Mac app experience.

## How we decide the app is useful

Use an isolated sample Mac profile with two similarly named files, a locked backup, optional folders with denied access and two comparable scans. Ask a participant to find the largest increase, keep a current file, remove an old one and explain the result. Avoid coaching them toward particular controls.

Record completion, where help was needed, wrong selections caught at review and the participant's prediction of available space. A wrong file moved, a hidden failure reported as success or a participant believing the whole disk was scanned after access was denied blocks sign-off on that flow. Repeat after corrections. Collect these observations in consented sessions without adding in-app telemetry.

## Current evidence

[Cargo metadata](../Cargo.toml) identifies the existing Rust package as v0.2.0. The browser prototype uses invented data and resets on reload. Its ring and history show the intended interaction. The [v0.3 sandbox experiment](v0.3.md) verified a temporary grant and recovery on one Mac. Production permissions, performance and App Store distribution still need proof. The roadmap is a proposed scope baseline for the Mac product.
