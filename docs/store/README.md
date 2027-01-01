# Mac App Store draft

Use [English metadata](en-US.json) for Diskard 1.0.0, build 31, Utilities. Keep manual release selected. The listing and TestFlight notes have separate fields. Never include private signing files or real scan data in this folder.

The four 2560 × 1600 screenshots show Overview, History, Documents and Developer tools. Use the build 31 SwiftUI views with Demo Mode and synthetic history. The History gap represents two unmeasured days.

## Internal verification

1. Confirm macOS 1.0.0 (31), completed processing and internal testing eligibility in App Store Connect. Resolve any compliance declaration with the owner.
2. Use an authorized internal tester on a disposable Apple silicon Mac with TestFlight. Verify the installed version and build. Avoid replacing an existing personal installation.
3. Follow the What to Test field. Test cancellation and Finder restore on generated files only. Record the receipt and rescan separately from changes to available space.
4. Check launch offline, sandbox access after reopening, and access to every free feature without a purchase. Record StoreKit separately. Never make a real purchase for this check.
5. Record evidence per check. Keep external testing, App Review and release separate.

Before submission, verify owner contact details, rights, age rating, privacy answers, availability, free pricing and optional tip products. Confirm the selected build and check support links without authentication.

## Build 31 eligibility evidence

Apple completed [the private upload](https://github.com/connectwithprakash/diskard/actions/runs/53140828033) without processing errors or warnings. The first eligibility check below took place before assigning any internal testers.

| Check | Observed value |
| --- | --- |
| App and platform | org.diskard.Mac, MAC_OS |
| Version and build | 1.0.0 (31) |
| Processing | VALID, unexpired |
| Owner-approved declaration, read back from Apple | usesNonExemptEncryption = false |
| Internal state after declaration | READY_FOR_BETA_TESTING |
| External state | READY_FOR_BETA_SUBMISSION |
| Store version | PREPARE_FOR_SUBMISSION, MANUAL |

For each install, record the TestFlight version and build, OS version, CPU, first launch result and whether the run used Demo Mode or disposable files. Keep tester identities, invitation links and redemption codes out of the report. An installation of the Developer ID archive cannot serve as TestFlight evidence.

## Installed TestFlight check

On macOS 26.6.2 arm64, the TestFlight library installed and opened Diskard 1.0.0 (31). The installed bundle reported org.diskard.Mac and had a Store receipt. Strict verification on the host passed with the TestFlight Beta Distribution signing chain.

| Demo Mode action | Result |
| --- | --- |
| Scan Sample Mac | 243 files, including 228 Documents |
| Search Documents for Field guide | One PDF, 42.5 MB |
| Select edition 002 in Duplicates, review and cancel | One 300 KB item remained selected |
| Check the plan and simulate the move | Receipt showed one of one moved to Demo Trash, no real space freed |
| Rescan and compare again | 242 files, 227 Documents, edition 002 absent and edition 003 still available |

This exercise used fictional data on the installed beta. It did not test real Trash recovery, purchases, offline launch, or the external invitation path.
