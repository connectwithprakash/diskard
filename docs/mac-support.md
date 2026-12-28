# Diskard for Mac support and privacy

This guide covers the direct-download Apple Silicon build of Diskard 0.9.0. The deployment target is macOS 14. Use Try Demo to practice with fictional files. Demo cleanup changes only the simulation.

## Reading a scan

Choose the locations you want to measure. If a location is skipped, its size is unknown. A partial scan does not establish how much space you could recover. History compares complete manual scans of matching locations. A gap in the line means a day passed without a measurement. A change across that gap does not tell you when the files changed.

## Reviewing cleanup

Review the full paths and the copy you intend to keep before confirming a move. If you chose the wrong item, leave Trash intact and check the receipt. Use the recovery action if available, or locate the item in Finder's Trash and use Put Back when offered. Check its original location before retrying any failed item. A move to Trash may leave disk usage unchanged.

## What stays on your Mac

Diskard processes storage scans locally. File names and paths appear in results. Duplicate comparison can read the contents of eligible local files. Diskard uses macOS bookmarks to remember authorized locations. Remove locations you no longer want scanned.

- In Settings, Keep scan history saves category sizes, timestamps, identifiers and a fingerprint of the scan scope for up to 90 days. Turning it off stops new entries. Choose Erase history to remove saved comparisons.
- Remember last summary is separate. Turn it off if you do not want the summary saved.
- Hidden suggestions use local fingerprints. Restore all suggestions clears those exclusions. Erasing history does not change your files, last summary or exclusions.

The app does not need a Diskard account. Opening the project link uses your browser. Apple handles optional StoreKit requests. Tips do not unlock features. Your cloud provider may separately manage synchronized folders.

## Getting help

Open [the Diskard project](https://github.com/connectwithprakash/diskard) from Settings. For a general bug, include the app version and build number, macOS version, window size, steps and expected result. GitHub issues are public. Reproduce in Try Demo where possible. Remove identifying paths, file names, account details and private screenshots before sharing anything. Report a security warning without overriding it.
