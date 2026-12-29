# Diskard for Mac support and privacy

This guide covers Diskard for Mac 1.0.0 for Apple Silicon. The deployment target is macOS 14. Use Try Demo to practice with fictional files. Demo cleanup changes only the simulation.

## Reading a scan

Choose the locations you want to measure. If a location is skipped, its size is unknown. A partial scan does not establish how much space you could recover. History compares complete manual scans of matching locations. A gap in the line means a day passed without a measurement. A change across that gap does not tell you when the files changed.

## Reviewing cleanup

Review the full paths and the copy you intend to keep before confirming a move. If you chose the wrong item, leave Trash intact and check the receipt. Note the original folder on the receipt. Choose Show in Trash when available, or open Trash in Finder and check the file name and size. Drag the item back to its original folder. If Finder offers Put Back, you can use it instead. Keep both copies if a name is already taken. Verify the recovered file and rescan before retrying any failed item. A move to Trash may leave disk usage unchanged.

## What stays on your Mac

Diskard processes storage scans locally. File names and paths appear in results. Duplicate comparison can read the contents of eligible local files. Diskard uses macOS bookmarks to remember authorized locations. Remove locations you no longer want scanned.

- In Settings, Keep scan history saves category sizes, timestamps, identifiers and a fingerprint of the scan scope for up to 90 days. Turning it off stops new entries. Choose Erase history to remove saved comparisons.
- Remember last summary is separate. Turn it off if you do not want the summary saved.
- Hidden suggestions use local fingerprints. Restore all suggestions clears those exclusions. Erasing history does not change your files, last summary or exclusions.

The app does not need a Diskard account. Opening the project link uses your browser. Apple handles optional StoreKit requests. All features are free. If the store is unavailable, you can continue without tipping. Your cloud provider may separately manage synchronized folders.

## Getting help

Open [the Diskard project](https://github.com/connectwithprakash/diskard) from Settings. For a general bug, include the app version and build number, macOS version, window size, steps and expected result. GitHub issues are public. Reproduce in Try Demo where possible. Remove identifying paths, file names, account details and private screenshots before sharing anything. Report a security warning without overriding it.
