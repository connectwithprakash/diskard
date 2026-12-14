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
