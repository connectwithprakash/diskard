# Recording milestones and publishing Diskard

| Event | Automation | What to verify |
| --- | --- | --- |
| Pull request | [CI](../.github/workflows/ci.yml) | Formatting, Clippy, Rust and terminal tests on macOS and Linux, Mac probe build and browser flows |
| Push to main | [Release Please](../.github/workflows/release-please.yml) runs CI and then prepares or updates a release PR | Check the proposed version, changelog, lockfile and all three published manifests. Keep the probe private. |
| Merge the release PR | Release Please creates a tag and GitHub release. Its output directly calls [distribution](../.github/workflows/release.yml). | Check the tag, five archives, five checksum files and package versions on crates.io. Rerun failed jobs for the original run if needed. |
| Stable public release | [Tap workflow](https://github.com/connectwithprakash/homebrew-tap/actions/workflows/diskard.yml) checks every four hours or on manual dispatch | It verifies four supported downloads before updating the formula with the tap's own token. Check the version in the tap and run the formula test. |

A product milestone can finish before a public package release. Link its story IDs to the local validation record. Use conventional commits for release notes. A release PR merge authorizes publication of the CLI and libraries. The sandbox experiment and browser prototype are development tools.

Configure crates.io Trusted Publishing separately for diskard-core, diskard-tui and diskard. Use repository `connectwithprakash/diskard`, workflow `release-please.yml`, and no environment. A manual dispatch on main tests only identity exchange. It cannot prove authorization for every crate. Confirm each mapping in the registry before relying on the next publication. The Homebrew tap reads public releases independently. No cross-repository secret is needed. GitHub's [workflow trigger rules](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/trigger-a-workflow) make bot-created tag events unreliable as a handoff.

After upload, run the tap job with `gh workflow run diskard.yml --repo connectwithprakash/homebrew-tap` for immediate sync. A checksum failure requires investigation. Never replace a recorded hash just to make the job pass.

## Rust and Mac version boundaries

Release Please owns the stable Rust CLI and libraries. The manifest and cli-version.txt record the last integrated Rust version. The simple strategy updates explicit TOML fields in diskard, diskard-core and diskard-tui and the corresponding lock records. The Rust workspace strategy also rewrites private members. Keep the bridge aligned with Info.plist and leave the private scope probe independent. Never adjust the Rust manifest to match a Mac product milestone.

For example, a Rust v0.4.0 proposal following v0.3.0 can coexist with Diskard for Mac 0.9.0 build 27 and a future Mac 1.0.0. Changes confined to excluded directories are filtered. Shared engine changes can carry a mac scope, so review the generated notes before approving a Rust release. Use the separate mac-v tag namespace for a Mac artifact.

The pinned action uses release-please 17.3.0. Its TOML parser wraps scalar values, so the lock selector reads name.value. Update both the action pin and rehearsal dependency together. CI generates an in-memory proposal, parses the proposed tag and checks the resulting versions in a temporary tree. For a generated PR, the read-only preview checks the exact changed paths against the triggering main revision and packages all three crates together. Inspect the preview in the Release Please run before approving the release PR. The bot's PR may have no independent pull_request run.

To rehearse an existing proposal, check out its head in a disposable worktree. Run the trusted tests/release_versions.py from its base with Python 3.11 or later, passing --base and the base SHA. Then run the following command.

```sh
cargo package --locked -p diskard-core -p diskard-tui -p diskard
```

This packages and verifies local archives without registry publication. Keep the release PR open until publication is explicitly approved. Never merge a release PR to test the pipeline.
