use std::path::Path;

use crate::error::{Error, Result};
use crate::finding::Finding;

/// How to delete files.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DeleteMode {
    /// Move to system trash (default, recoverable).
    Trash,
    /// Permanently delete (irreversible).
    Permanent,
    /// Only show what would be deleted.
    DryRun,
}

/// Counts and estimated logical sizes from the scan, never measured space gains.
#[derive(Debug, Default)]
pub struct CleanResult {
    pub planned_count: usize,
    pub planned_bytes: u64,
    pub moved_count: usize,
    pub moved_bytes: u64,
    /// Permanent deletions only. Dry runs and Trash moves do not count.
    pub deleted_count: usize,
    pub deleted_bytes: u64,
    /// Compatibility field. Always zero because no free space gain is measured.
    pub freed_bytes: u64,
    pub errors: Vec<(String, String)>,
}

/// Plan the given findings, recording only successful operations as completed.
pub fn clean(findings: &[Finding], mode: DeleteMode) -> Result<CleanResult> {
    Ok(clean_with(findings, mode, delete_path))
}

fn clean_with(
    findings: &[Finding],
    mode: DeleteMode,
    mut apply: impl FnMut(&Path, DeleteMode) -> Result<()>,
) -> CleanResult {
    let mut report = CleanResult::default();
    for finding in findings {
        report.planned_count += 1;
        report.planned_bytes = report.planned_bytes.saturating_add(finding.size_bytes);
        if mode == DeleteMode::DryRun {
            continue;
        }
        match apply(&finding.path, mode) {
            Ok(()) if mode == DeleteMode::Trash => {
                report.moved_count += 1;
                report.moved_bytes = report.moved_bytes.saturating_add(finding.size_bytes);
            }
            Ok(()) => {
                report.deleted_count += 1;
                report.deleted_bytes = report.deleted_bytes.saturating_add(finding.size_bytes);
            }
            Err(e) => report
                .errors
                .push((finding.path.display().to_string(), e.to_string())),
        }
    }
    report
}

/// Delete a single path using the specified mode.
pub fn delete_path(path: &Path, mode: DeleteMode) -> Result<()> {
    if !matches!(mode, DeleteMode::DryRun) {
        if !path.is_absolute()
            || path.file_name().is_none()
            || path
                .components()
                .any(|c| c == std::path::Component::ParentDir)
            || dirs::home_dir().as_deref() == Some(path)
        {
            return Err(Error::Config(
                "Expected an absolute, non-root cleanup target".into(),
            ));
        }
        for part in path.ancestors() {
            if part
                .symlink_metadata()
                .map_err(|e| Error::io(part, e))?
                .is_symlink()
            {
                return Err(Error::Config(
                    "Refusing cleanup through a symbolic link".into(),
                ));
            }
        }
    }
    match mode {
        DeleteMode::Trash => {
            trash::delete(path).map_err(|e| Error::Trash(e.to_string()))?;
        }
        DeleteMode::Permanent => {
            if path.is_dir() {
                std::fs::remove_dir_all(path).map_err(|e| Error::io(path, e))?;
            } else {
                std::fs::remove_file(path).map_err(|e| Error::io(path, e))?;
            }
        }
        DeleteMode::DryRun => {
            // No-op
        }
    }

    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::finding::{Category, RiskLevel};

    #[test]
    fn a06_partial_trash_only_counts_successes() {
        let findings = [("ok", 4), ("failed", 8)].map(|(name, size_bytes)| Finding {
            path: name.into(),
            category: Category::Generic,
            risk: RiskLevel::Safe,
            size_bytes,
            description: String::new(),
            last_modified: None,
        });
        // Inject a backend so the test never uses the real Trash.
        let report = clean_with(&findings, DeleteMode::Trash, |path, mode| {
            assert_eq!(mode, DeleteMode::Trash);
            if path == Path::new("failed") {
                return Err(Error::Trash("permission denied".into()));
            }
            Ok(())
        });
        assert_eq!((report.planned_count, report.planned_bytes), (2, 12));
        assert_eq!((report.moved_count, report.moved_bytes), (1, 4));
        assert_eq!((report.deleted_count, report.deleted_bytes), (0, 0));
        assert_eq!(report.freed_bytes, 0);
        assert_eq!(report.errors.len(), 1);
        assert_eq!(report.errors[0].0, "failed");
    }
}
