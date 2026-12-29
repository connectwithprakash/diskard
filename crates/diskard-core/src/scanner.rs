use std::time::{Duration, Instant, SystemTime};

use crate::config::Config;
use crate::error::Result;
use crate::finding::{Category, Finding, RiskLevel};
use crate::recognizer::Recognizer;

/// Results from a scan operation.
pub struct ScanResult {
    pub findings: Vec<Finding>,
    pub total_reclaimable: u64,
    pub scan_duration: Duration,
    pub errors: Vec<String>,
}

/// How to sort findings.
#[derive(Debug, Clone, Copy, Default)]
pub enum SortOrder {
    #[default]
    Size,
    Risk,
    Category,
}

/// Options for controlling scan behavior.
pub struct ScanOptions {
    pub max_risk: RiskLevel,
    pub min_size: u64,
    pub category: Option<Category>,
    pub older_than: Option<Duration>,
    pub sort: SortOrder,
}

impl Default for ScanOptions {
    fn default() -> Self {
        Self {
            max_risk: RiskLevel::Risky,
            min_size: 0,
            category: None,
            older_than: None,
            sort: SortOrder::Size,
        }
    }
}

/// Run all enabled recognizers in parallel and collect findings.
pub fn scan(
    recognizers: &[Box<dyn Recognizer>],
    config: &Config,
    options: &ScanOptions,
) -> ScanResult {
    let start = Instant::now();

    // Filter to enabled recognizers, optionally by category
    let enabled: Vec<&Box<dyn Recognizer>> = recognizers
        .iter()
        .filter(|r| config.is_recognizer_enabled(r.id()))
        .filter(|r| options.category.is_none() || Some(r.category()) == options.category)
        .collect();

    // Run recognizers sequentially to avoid file descriptor exhaustion.
    // Each recognizer uses jwalk (rayon-based) internally for dir_size,
    // and running them all in parallel can exceed the OS open-file limit.
    let results: Vec<Result<Vec<Finding>>> = enabled
        .iter()
        .map(|recognizer| {
            log::debug!("Running recognizer: {}", recognizer.name());
            recognizer.scan()
        })
        .collect();

    let mut findings = Vec::new();
    let mut errors = Vec::new();

    for result in results {
        match result {
            Ok(mut f) => findings.append(&mut f),
            Err(e) => errors.push(e.to_string()),
        }
    }

    // Filter by config
    let now = SystemTime::now();
    findings.retain(|f| {
        if f.risk > options.max_risk || f.size_bytes < options.min_size {
            return false;
        }
        if config.is_path_ignored(&f.path) {
            return false;
        }
        if let Some(max_age) = options.older_than {
            let old = |time| now.duration_since(time).is_ok_and(|age| age >= max_age);
            if let Some(time) = f.last_modified {
                return old(time);
            }
            // Built-in recognizers do not supply aggregate timestamps. Check the
            // entire candidate only when requested, including hidden descendants.
            return f.path.is_absolute()
                && !f.path.is_symlink()
                && jwalk::WalkDir::new(&f.path)
                    .skip_hidden(false)
                    .follow_links(false)
                    .into_iter()
                    .all(|entry| {
                        entry.is_ok_and(|e| {
                            !e.file_type().is_symlink()
                                && e.path()
                                    .symlink_metadata()
                                    .and_then(|m| m.modified())
                                    .is_ok_and(old)
                        })
                    });
        }
        true
    });

    // Sort
    match options.sort {
        SortOrder::Size => findings.sort_by_key(|a| std::cmp::Reverse(a.size_bytes)),
        SortOrder::Risk => findings.sort_by_key(|a| std::cmp::Reverse(a.risk)),
        SortOrder::Category => findings.sort_by_cached_key(|a| a.category.to_string()),
    }

    let total_reclaimable = findings
        .iter()
        .map(|f| f.size_bytes)
        .fold(0_u64, u64::saturating_add);

    ScanResult {
        findings,
        total_reclaimable,
        scan_duration: start.elapsed(),
        errors,
    }
}
