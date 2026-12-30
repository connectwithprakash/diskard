//! Read-only scope inventory for native scans. This reports measurements,
//! never cleanup candidates. The OS sandbox remains the access boundary.

use std::collections::{BTreeMap, HashMap, HashSet};
use std::fs::{self, Metadata};
use std::io;
use std::os::unix::fs::MetadataExt;
use std::path::{Component, Path, PathBuf};

#[derive(Debug)]
pub struct Volume {
    /// First explicitly requested path on this device.
    pub root: PathBuf,
    pub total_bytes: u64,
    /// Available to the current user, excluding reserved space.
    pub available_bytes: u64,
}

#[derive(Debug, Default, serde::Serialize)]
pub struct CategorySize {
    pub files: u64,
    pub bytes: u64,
}

// Display grouping only. This is never evidence that a file is removable.
// All immediate children share the same ancestor precedence and bundle.
fn folder_category(parent: &Path) -> Option<&'static str> {
    for part in parent.ancestors() {
        match part.file_name().and_then(|s| s.to_str()) {
            Some("node_modules" | "DerivedData" | ".cargo" | ".git" | ".gradle") => {
                return Some("Developer")
            }
            Some("Caches") => return Some("Caches"),
            Some(s) if s.ends_with(".app") => return Some("Applications"),
            _ => {}
        }
    }
    None
}

fn file_category(path: &Path) -> &'static str {
    let extension = path
        .extension()
        .unwrap_or_default()
        .to_string_lossy()
        .to_ascii_lowercase();
    match extension.as_str() {
        "rs" | "swift" | "js" | "ts" | "py" | "cpp" | "java" | "go" | "h" | "c" => "Developer",
        "jpg" | "jpeg" | "png" | "heic" | "mov" | "mp4" | "gif" | "webp" | "mkv" => {
            "Photos & video"
        }
        "gguf" | "safetensors" | "onnx" => "AI models",
        "zip" | "dmg" | "pkg" | "tar" | "gz" | "7z" => "Archives & installers",
        "pdf" | "txt" | "pages" | "doc" | "docx" | "xlsx" | "md" | "key" | "csv" | "pptx" => {
            "Documents"
        }
        _ => "Other",
    }
}

#[derive(Debug, Default)]
pub struct Inventory {
    pub groups: BTreeMap<&'static str, HashMap<PathBuf, CategorySize>>,
    pub categories: BTreeMap<&'static str, CategorySize>,
    /// Entries examined, including roots, duplicates and excluded links.
    pub visited: u64,
    /// Unique regular files by device and inode.
    pub files: u64,
    pub logical_bytes: u64,
    /// Estimate from allocated 512-byte blocks. APFS clones may share
    /// extents across inodes, so this cannot predict freed space.
    pub allocated_bytes: Option<u64>,
    pub links_excluded: u64,
    pub skipped: Vec<(PathBuf, String)>,
    pub cancelled: bool,
    pub volumes: Vec<Volume>,
}

fn grouping<'a>(parent: &'a Path, home: Option<&Path>) -> (Option<&'static str>, &'a Path) {
    let inherited = match crate::artifacts::group(parent, home).map(|g| g.0) {
        Some("ollama") => Some("AI models"),
        Some("npm" | "hermesCache" | "uv" | "pip") => Some("Caches"),
        Some("rustDebug" | "hermesInstall" | "simulator" | "deviceSupport") => Some("Developer"),
        _ => folder_category(parent),
    };
    let location = if inherited == Some("Applications") {
        parent
            .ancestors()
            .filter(|p| p.extension().is_some_and(|e| e == "app"))
            .last()
            .unwrap_or(parent)
    } else {
        parent
    };
    (inherited, location)
}

impl Inventory {
    /// Coverage of the requested roots only. Excludes links and special files.
    pub fn complete(&self) -> bool {
        !self.cancelled && self.skipped.is_empty() && !self.volumes.is_empty()
    }

    fn visit(&mut self, progress: &mut impl FnMut(&Inventory) -> bool) -> bool {
        self.visited += 1;
        self.cancelled = !progress(self);
        !self.cancelled
    }

    fn add_file(
        &mut self,
        path: &Path,
        metadata: &Metadata,
        inherited: Option<&'static str>,
        location: &Path,
        record: &mut impl FnMut(&'static str, &Path, &Metadata),
    ) {
        self.files += 1;
        if let Some(bytes) = self.logical_bytes.checked_add(metadata.len()) {
            self.logical_bytes = bytes;
            let key = inherited.unwrap_or_else(|| file_category(path));
            record(key, path, metadata);
            let groups = self.groups.entry(key).or_default();
            let detail = match groups.get_mut(location) {
                Some(detail) => detail,
                None => groups.entry(location.to_owned()).or_default(),
            };
            detail.files += 1;
            detail.bytes += metadata.len();
            let group = self.categories.entry(key).or_default();
            group.files += 1;
            group.bytes += metadata.len();
        } else {
            self.skipped
                .push((path.into(), "logical size overflow".into()));
        }
        self.allocated_bytes = self
            .allocated_bytes
            .and_then(|n| n.checked_add(metadata.blocks().checked_mul(512)?));
    }
}

#[cfg(any(target_os = "macos", test))]
fn dataless(flags: u32) -> bool {
    // Darwin sys/stat.h SF_DATALESS. Enumerating this folder can fetch cloud data.
    flags & 0x4000_0000 != 0
}

#[test]
fn cloud_flag_is_independent_of_other_flags() {
    assert!(dataless(0x4000_0001));
    assert!(!dataless(1));
}

// symlink_metadata alone would still follow links in intermediate components.
// Check prefixes before traversing a requested root or a queued directory.
fn checked_metadata(path: &Path) -> io::Result<Metadata> {
    if !path.is_absolute() {
        return Err(io::Error::other("expected an absolute root"));
    }
    let mut current = PathBuf::new();
    let mut last = None;
    for component in path.components() {
        if component == Component::ParentDir {
            return Err(io::Error::other("parent components are not allowed"));
        }
        current.push(component);
        let metadata = fs::symlink_metadata(&current)?;
        if metadata.is_symlink() {
            return Err(io::Error::other("symbolic link in path"));
        }
        #[cfg(target_os = "macos")]
        if metadata.is_dir() && dataless(std::os::macos::fs::MetadataExt::st_flags(&metadata)) {
            return Err(io::Error::other("cloud folder unavailable offline"));
        }
        last = Some(metadata);
    }
    last.ok_or_else(|| io::Error::other("missing path"))
}

/// Measure explicit absolute roots (without symlink components) synchronously.
/// Invoke on a worker thread. The callback runs for each attempted entry.
/// Returning false ends the scan and retains its partial measurements.
/// No progress or cancellation state is shared across scans.
pub fn scan(roots: &[PathBuf], progress: impl FnMut(&Inventory) -> bool) -> Inventory {
    scan_with_files(roots, progress, |_, _, _, _| {})
}

/// Observe each counted file once, on the scanner thread, without another traversal.
pub fn scan_with_files(
    roots: &[PathBuf],
    progress: impl FnMut(&Inventory) -> bool,
    file: impl FnMut(&'static str, &Path, &Path, &Metadata),
) -> Inventory {
    scan_for_home(roots, None, progress, file)
}

/// Use an explicit home directory for anchored display rules. No file access is granted.
pub fn scan_for_home(
    roots: &[PathBuf],
    home: Option<&Path>,
    mut progress: impl FnMut(&Inventory) -> bool,
    mut file: impl FnMut(&'static str, &Path, &Path, &Metadata),
) -> Inventory {
    let mut result = Inventory {
        allocated_bytes: Some(0),
        ..Inventory::default()
    };
    // Entries below a directory stay on the same device. Store that device
    // once instead of repeating it in every file identity.
    let mut devices: HashMap<u64, HashSet<u64>> = HashMap::new();
    let mut pending = Vec::new();

    for root in roots {
        let mut record = |key, path: &Path, meta: &Metadata| file(key, root, path, meta);
        if !result.visit(&mut progress) {
            return result;
        }
        pending.push((root.clone(), None));
        while let Some((path, expected_identity)) = pending.pop() {
            let metadata = match checked_metadata(&path) {
                Ok(m) => m,
                Err(e) => {
                    result.skipped.push((path, e.to_string()));
                    continue;
                }
            };
            let dev = metadata.dev();
            if expected_identity.is_some_and(|id| id != (dev, metadata.ino())) {
                result
                    .skipped
                    .push((path, "directory changed during scan".into()));
                continue;
            }
            let seen = devices.entry(dev).or_default();
            if !seen.insert(metadata.ino()) {
                continue;
            }
            if seen.len() == 1 {
                match fs2::statvfs(&path) {
                    Ok(stats) => result.volumes.push(Volume {
                        root: path.clone(),
                        total_bytes: stats.total_space(),
                        available_bytes: stats.available_space(),
                    }),
                    Err(e) => result.skipped.push((path.clone(), e.to_string())),
                }
            }
            if metadata.is_file() {
                let (inherited, location) = grouping(path.parent().unwrap_or(&path), home);
                result.add_file(&path, &metadata, inherited, location, &mut record);
                continue;
            }
            if !metadata.is_dir() {
                result.skipped.push((path, "unsupported root type".into()));
                continue;
            }
            let entries = match fs::read_dir(&path) {
                Ok(entries) => entries,
                Err(e) => {
                    result.skipped.push((path, e.to_string()));
                    continue;
                }
            };
            let (inherited, location) = grouping(&path, home);
            for entry in entries {
                if !result.visit(&mut progress) {
                    return result;
                }
                let entry = match entry {
                    Ok(entry) => entry,
                    Err(e) => {
                        result.skipped.push((path.clone(), e.to_string()));
                        continue;
                    }
                };
                match entry.metadata() {
                    Err(e) => result.skipped.push((entry.path(), e.to_string())),
                    Ok(m) if m.is_symlink() => result.links_excluded += 1,
                    Ok(m) if m.dev() != dev => result
                        .skipped
                        .push((entry.path(), "nested volume requires its own root".into())),
                    Ok(m) if m.is_dir() => pending.push((entry.path(), Some((dev, m.ino())))),
                    Ok(m) if m.is_file() && seen.insert(m.ino()) => {
                        result.add_file(&entry.path(), &m, inherited, location, &mut record);
                    }
                    _ => {}
                }
            }
        }
    }
    result
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::os::unix::fs::symlink;

    #[test]
    fn anchored_storage_coverage() {
        let tmp = fixture();
        let home = tmp.path();
        for file in [
            ".ollama/models/blobs/sha256-x",
            ".hermes/cache/uv/a",
            ".cache/uv/archive-v0/pkg/thing.py",
            ".npm/_cacache/content-v2/x",
            ".hermes/installs/id/lib",
            "Library/Developer/CoreSimulator/Devices/a",
            "mock/.ollama/models/blobs/x",
            ".hermes/installs-old/x",
        ] {
            let path = home.join(file);
            std::fs::create_dir_all(path.parent().unwrap()).unwrap();
            std::fs::write(path, b"x").unwrap();
        }
        let report = scan_for_home(&[home.into()], Some(home), |_| true, |_, _, _, _| {});
        assert_eq!(report.categories["AI models"].bytes, 1);
        assert_eq!(report.categories["Developer"].bytes, 2);
        assert_eq!(report.categories["Caches"].bytes, 3);
        assert_eq!(report.categories["Other"].bytes, 2);
        assert_eq!(report.logical_bytes, 8);
    }

    fn fixture() -> tempfile::TempDir {
        let temp = std::env::temp_dir().canonicalize().unwrap();
        tempfile::tempdir_in(temp).unwrap()
    }

    #[test]
    fn a04_rejects_intermediate_symlinks_and_parent_components() {
        let dir = fixture();
        let scope = dir.path().join("scope");
        let outside = dir.path().join("outside");
        fs::create_dir(&scope).unwrap();
        fs::create_dir(&outside).unwrap();
        fs::write(outside.join("secret"), b"not granted").unwrap();
        symlink(&outside, scope.join("alias")).unwrap();
        let usage = scan(
            &[scope.join("alias/secret"), scope.join("../outside")],
            |_| true,
        );
        assert!(!usage.complete());
        assert_eq!(usage.skipped.len(), 2);
        assert_eq!(usage.files, 0);
    }

    #[test]
    fn a04_swapping_the_open_directory_for_a_link_never_counts_an_outside_file() {
        let dir = fixture();
        let scope = dir.path().join("scope");
        let outside = dir.path().join("outside");
        fs::create_dir(&scope).unwrap();
        fs::create_dir(&outside).unwrap();
        fs::write(scope.join("file"), b"ok").unwrap();
        fs::write(outside.join("file"), b"not granted").unwrap();
        let usage = scan(std::slice::from_ref(&scope), |progress| {
            if progress.visited == 2 {
                fs::rename(&scope, dir.path().join("moved")).unwrap();
                symlink(&outside, &scope).unwrap();
            }
            true
        });
        assert!(usage.logical_bytes <= 2, "{usage:?}");
    }

    #[test]
    fn a03_sparse_bytes_are_not_allocated_bytes_or_free_space() {
        let dir = fixture();
        let path = dir.path().join("sparse");
        let length = 32 * 1024 * 1024;
        let sparse = fs::File::create(&path).unwrap();
        sparse.set_len(length).unwrap();
        let expected = sparse.metadata().unwrap().blocks() * 512;
        let usage = scan(&[dir.path().into()], |_| true);
        assert!(usage.complete(), "{usage:?}");
        assert_eq!(usage.logical_bytes, length);
        assert_eq!(usage.allocated_bytes, Some(expected));
        assert!(expected < length, "test fixture must support sparse files");
        assert_eq!(usage.volumes.len(), 1);
        let volume = &usage.volumes[0];
        assert_eq!(volume.total_bytes, fs2::total_space(dir.path()).unwrap());
        assert!(volume.available_bytes <= volume.total_bytes);
    }

    #[test]
    fn a04_overlapping_roots_links_and_cycles_do_not_inflate_the_inventory() {
        let dir = fixture();
        let scope = dir.path().join("scope");
        let nested = scope.join("nested");
        fs::create_dir_all(&nested).unwrap();
        let path = nested.join("file");
        fs::write(&path, b"hello").unwrap();
        fs::hard_link(&path, scope.join("second-name")).unwrap();
        fs::write(dir.path().join("outside"), b"not granted").unwrap();
        symlink(&scope, nested.join("cycle")).unwrap();
        symlink(dir.path(), scope.join("escape")).unwrap();
        let usage = scan(&[nested, scope.clone(), scope], |_| true);
        assert!(usage.complete(), "{usage:?}");
        assert_eq!(usage.files, 1);
        assert_eq!(usage.logical_bytes, 5);
        assert_eq!(
            usage.allocated_bytes,
            Some(path.metadata().unwrap().blocks() * 512)
        );
        assert_eq!(usage.links_excluded, 2);
        assert_eq!(usage.volumes.len(), 1);
    }

    #[test]
    fn a01_failed_roots_are_not_reported_as_empty() {
        let dir = fixture();
        let missing = dir.path().join("missing");
        let alias = dir.path().join("alias");
        symlink(dir.path(), &alias).unwrap();
        let readable = dir.path().join("readable");
        fs::write(&readable, b"ok").unwrap();
        let usage = scan(&[readable, missing.clone(), alias.clone()], |_| true);
        assert!(!usage.complete());
        assert_eq!(usage.logical_bytes, 2);
        assert_eq!(usage.skipped.len(), 2);
        assert!(usage.skipped.iter().any(|(p, _)| *p == missing));
        assert!(usage.skipped.iter().any(|(p, _)| *p == alias));
        assert!(!scan(&[], |_| true).complete());
    }

    #[test]
    fn a05_cancel_stops_progress_and_next_scan_starts_fresh() {
        let dir = fixture();
        for i in 0..32 {
            fs::write(dir.path().join(i.to_string()), b"x").unwrap();
        }
        let roots = [dir.path().to_owned()];
        let mut calls = 0;
        let cancelled = scan(&roots, |progress| {
            calls += 1;
            assert!(progress.visited <= 4);
            progress.visited < 4
        });
        assert!(cancelled.cancelled);
        assert!(!cancelled.complete());
        assert!(calls > 1);
        assert!(cancelled.files < 32);
        let restarted = scan(&roots, |_| true);
        assert!(restarted.complete());
        assert_eq!(restarted.files, 32);
    }
}

#[cfg(test)]
mod category_tests {
    use super::*;
    #[test]
    fn b05_b06_partition_unique_files_even_in_nested_roots() {
        let tmp = tempfile::tempdir().unwrap();
        let root = tmp.path().canonicalize().unwrap();
        let cache = root.join("node_modules");
        fs::create_dir(&cache).unwrap();
        fs::write(cache.join("icon.png"), b"asset").unwrap();
        fs::write(root.join("test.PDF"), b"abc").unwrap();
        fs::write(root.join("movie.mov"), b"film").unwrap();
        fs::write(root.join("unknown"), b"x").unwrap();
        let result = scan(&[root, cache], |_| true);
        assert_eq!(result.categories["Developer"].bytes, 5);
        assert_eq!(result.categories["Documents"].bytes, 3);
        assert_eq!(result.categories["Photos & video"].bytes, 4);
        assert_eq!(result.categories["Other"].bytes, 1);
        assert_eq!(
            result.categories.values().map(|c| c.bytes).sum::<u64>(),
            result.logical_bytes
        );
    }
}

#[cfg(test)]
mod breakdown_tests {
    use super::*;

    #[test]
    fn siblings_share_ancestors_but_keep_extension_and_nearest_override() {
        let root = tempfile::tempdir_in(std::env::temp_dir().canonicalize().unwrap()).unwrap();
        for name in [
            "a.pdf",
            "b.jpg",
            "Editor.app/Contents/a.pdf",
            "Editor.app/Contents/b.jpg",
            "Editor.app/Caches/a.pdf",
            "Editor.app/Caches/.git/b.jpg",
        ] {
            let path = root.path().join(name);
            fs::create_dir_all(path.parent().unwrap()).unwrap();
            fs::write(path, b"x").unwrap();
        }
        let result = scan(
            &[
                root.path().join("Editor.app/Caches/a.pdf"),
                root.path().into(),
            ],
            |_| true,
        );
        assert_eq!(result.files, 6);
        assert_eq!(result.categories["Applications"].files, 2);
        for key in ["Documents", "Photos & video", "Developer", "Caches"] {
            assert_eq!(result.categories[key].files, 1);
        }
    }
    #[test]
    fn bundles_and_parent_folders_reconcile_without_merging_names() {
        let root = tempfile::tempdir_in(std::env::temp_dir().canonicalize().unwrap()).unwrap();
        for name in ["a", "b"] {
            let dir = root.path().join(name);
            let contents = dir.join("Editor.app/Contents");
            fs::create_dir_all(&contents).unwrap();
            fs::write(contents.join("one"), b"abc").unwrap();
            fs::write(contents.join("two"), b"x").unwrap();
            fs::write(dir.join("unknown.xyz"), b"ab").unwrap();
        }
        let result = scan(&[root.path().into(), root.path().join("a")], |_| true);
        let apps = &result.groups["Applications"];
        assert_eq!(apps.len(), 2);
        assert_eq!(apps[&root.path().join("a/Editor.app")].bytes, 4);
        assert_eq!(result.groups["Other"].len(), 2);
        for (key, total) in &result.categories {
            assert_eq!(
                result.groups[key].values().map(|g| g.bytes).sum::<u64>(),
                total.bytes
            );
        }
    }
}
