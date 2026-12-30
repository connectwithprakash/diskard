//! Immutable per-scan index. File names share their containing directory.
//! Only one visible page crosses the bridge. Nothing is written to disk.
use serde::Deserialize;
use serde_json::{json, Value};
use std::{
    collections::{HashMap, HashSet},
    ffi::OsStr,
    fs::Metadata,
    ops::Range,
    os::unix::ffi::OsStrExt,
    os::unix::fs::MetadataExt,
    path::{Path, PathBuf},
    sync::Arc,
};

#[derive(Default)]
pub struct Index(HashMap<&'static str, Tree>);

#[derive(Default)]
struct Tree {
    home: Option<PathBuf>,
    // Raw OS bytes, including names that cannot be represented as UTF-8.
    names: Vec<u8>,
    active: Option<usize>,
    dirs: Vec<Directory>,
    lookup: HashMap<Arc<Path>, usize>,
    roots: Vec<usize>,
}

struct Directory {
    path: Arc<Path>,
    children: Vec<usize>,
    files: Vec<File>,
    parent: Option<usize>,
}

struct File {
    name: Range<usize>,
    bytes: u64,
    modified: Option<i64>,
    nanos: i64,
    device: u64,
    inode: u64,
}

#[derive(Deserialize, Default)]
#[serde(default)]
pub struct Query {
    category: String,
    inventory: bool,
    flat: bool,
    offset: usize,
    group: Option<PathBuf>,
    location: Option<PathBuf>,
    search: String,
    extension: String,
    minimum: u64,
    before: Option<i64>,
    sort: String,
    ascending: bool,
    expanded: HashSet<PathBuf>,
    collapsed: HashSet<PathBuf>,
    page: usize,
    focus: Option<PathBuf>,
}

#[derive(Default, Clone, Copy)]
struct Total {
    bytes: u64,
    files: u64,
    modified: Option<i64>,
}

impl Total {
    fn add(&mut self, other: Self) {
        self.bytes += other.bytes;
        self.files += other.files;
        self.modified = self.modified.max(other.modified);
    }
}

/// Group home children and system subtrees without merging similarly named folders.
pub fn other_location<'a>(dir: &'a Path, home: Option<&Path>) -> &'a Path {
    let depth = home.filter(|h| dir.starts_with(h)).map_or_else(
        || {
            if dir.starts_with("/System/Volumes/Data") {
                7
            } else if dir.starts_with("/System") || dir.starts_with("/Library") {
                4
            } else {
                dir.components().count()
            }
        },
        |h| h.components().count() + 1,
    );
    dir.ancestors()
        .nth(dir.components().count().saturating_sub(depth))
        .unwrap_or(dir)
}

impl Tree {
    fn name(&self, file: &File) -> &OsStr {
        OsStr::from_bytes(&self.names[file.name.clone()])
    }

    // The scanner enumerates one directory at a time. Trim spare slots as
    // we leave it, rather than retaining capacity until the end of a scan.
    fn switch_to(&mut self, next: Option<usize>) {
        if self.active != next {
            if let Some(i) = self.active {
                self.dirs[i].files.shrink_to_fit();
            }
            self.active = next;
        }
    }

    fn directory(&mut self, path: &Path, root: &Path) -> usize {
        if let Some(&i) = self.lookup.get(path) {
            return i;
        }
        let parent = path
            .parent()
            .filter(|_| path != root)
            .map(|p| self.directory(p, root));
        let i = self.dirs.len();
        let path: Arc<Path> = path.into();
        self.lookup.insert(path.clone(), i);
        self.dirs.push(Directory {
            path,
            children: vec![],
            files: vec![],
            parent,
        });
        if let Some(p) = parent {
            self.dirs[p].children.push(i)
        } else {
            self.roots.push(i)
        }
        i
    }
}

impl Index {
    pub fn record(&mut self, category: &'static str, root: &Path, path: &Path, m: &Metadata) {
        self.insert(
            category,
            root,
            path,
            File {
                name: 0..0,
                bytes: m.len(),
                modified: m.modified().ok().map(|_| m.mtime()),
                nanos: m.mtime_nsec(),
                device: m.dev(),
                inode: m.ino(),
            },
        );
    }

    pub fn sample(
        &mut self,
        category: &'static str,
        root: &Path,
        path: &Path,
        bytes: u64,
        modified: i64,
        inode: u64,
    ) {
        self.insert(
            category,
            root,
            path,
            File {
                name: 0..0,
                bytes,
                modified: Some(modified),
                nanos: 0,
                device: 0,
                inode,
            },
        );
    }

    fn insert(&mut self, category: &'static str, root: &Path, path: &Path, mut file: File) {
        let Some(name) = path.file_name() else { return };
        let tree = self.0.entry(category).or_default();
        let parent = path.parent().unwrap_or(path);
        // Siblings reuse only the directory index, never the previous file's metadata.
        let i = if let Some(active) = tree
            .active
            .filter(|&i| tree.dirs[i].path.as_ref() == parent)
        {
            active
        } else {
            let base = if category == "Applications" {
                parent
                    .ancestors()
                    .filter(|p| p.extension().is_some_and(|e| e == "app"))
                    .last()
                    .unwrap_or(root)
            } else {
                root
            };
            tree.directory(
                parent,
                if parent.starts_with(base) {
                    base
                } else {
                    parent
                },
            )
        };
        tree.switch_to(Some(i));
        let start = tree.names.len();
        tree.names.extend_from_slice(name.as_bytes());
        file.name = start..tree.names.len();
        tree.dirs[i].files.push(file);
    }

    // Borrow paths while aggregating. Each regular file still belongs
    // to exactly one inventory category and contributes to at most one lens.
    pub fn artifacts(&mut self, home: Option<&Path>) -> Vec<Value> {
        use std::collections::BTreeMap;
        #[derive(Default)]
        struct Summary {
            kind: &'static str,
            categories: BTreeMap<&'static str, u64>,
            files: u64,
            bytes: u64,
            latest: Option<i64>,
        }
        let mut groups = BTreeMap::<&Path, Summary>::new();
        for (&category, tree) in &mut self.0 {
            tree.home = home.map(Path::to_owned);
            for d in &tree.dirs {
                if d.files.is_empty() {
                    continue;
                }
                let Some((kind, root)) = diskard_core::artifacts::group(&d.path, home) else {
                    continue;
                };
                if root.to_str().is_none() {
                    continue;
                }
                let summary = groups.entry(root).or_default();
                summary.kind = kind;
                let subtotal = summary.categories.entry(category).or_default();
                for f in &d.files {
                    *subtotal += f.bytes;
                    summary.bytes += f.bytes;
                    summary.files += 1;
                    summary.latest = summary.latest.max(f.modified);
                }
            }
        }
        groups.into_iter().map(|(path,s)|json!({"path":path,"kind":s.kind,"categories":s.categories,"files":s.files,"bytes":s.bytes,"latest":s.latest})).collect()
    }

    pub fn finish(&mut self) {
        for tree in self.0.values_mut() {
            tree.switch_to(None);
            tree.lookup = HashMap::new();
            tree.names.shrink_to_fit();
            tree.dirs.shrink_to_fit();
        }
    }

    pub fn query(&self, mut q: Query) -> Option<Value> {
        let tree = self.0.get(q.category.as_str())?;
        if q.inventory {
            let mut rows = Vec::new();
            let mut next = q.page;
            let mut offset = q.offset;
            'batch: for d in tree.dirs.iter().skip(q.page) {
                for f in d.files.iter().skip(offset) {
                    if rows.len() == 512 {
                        break 'batch;
                    }
                    offset += 1;
                    if f.bytes < q.minimum {
                        continue;
                    }
                    let Some(stamp) = f.modified else { continue };
                    let path = d.path.join(tree.name(f));
                    if let Some(path) = path.to_str() {
                        rows.push(json!({"path":path,"folder":false,"depth":0,"expanded":false,
                        "files":1,"bytes":f.bytes,"modified":stamp,
                        "identity":format!("{}:{}:{}:{}:{}",f.device,f.inode,f.bytes,stamp,f.nanos)}));
                    }
                }
                offset = 0;
                next += 1;
                if rows.len() >= 512 || next - q.page >= 512 {
                    break;
                }
            }
            return Some(
                json!({"files":rows.len(),"bytes":0,"total":tree.dirs.len(),"page":next,"offset":offset,"rows":rows}),
            );
        }
        q.search = q.search.trim().to_lowercase();
        q.extension = q.extension.trim().trim_start_matches('.').to_lowercase();
        Some(tree.page(&q))
    }
}

impl Query {
    fn matches(&self, f: &File, name: &OsStr, parent_match: bool, parent: &Path) -> bool {
        f.bytes >= self.minimum
            && self
                .before
                .is_none_or(|limit| f.modified.is_some_and(|t| t <= limit))
            && (self.extension.is_empty()
                || Path::new(name)
                    .extension()
                    .is_some_and(|e| e.to_string_lossy().to_lowercase() == self.extension))
            && (parent_match
                || if self.search.contains('/') {
                    parent
                        .join(name)
                        .to_string_lossy()
                        .to_lowercase()
                        .contains(&self.search)
                } else {
                    name.to_string_lossy().to_lowercase().contains(&self.search)
                })
    }
}

const PAGE: usize = 100;
#[derive(Clone, Copy)]
enum Entry<'a> {
    Folder(usize),
    Leaf(usize, &'a File),
}

impl Tree {
    fn page(&self, q: &Query) -> Value {
        // Only scoped queries need membership. Recheck once per directory
        // so nested groups (e.g. build logs) cannot leak into their parent.
        let included = |d: &Directory| {
            q.location
                .as_deref()
                .is_none_or(|loc| other_location(&d.path, self.home.as_deref()) == loc)
                && q.group.as_deref().is_none_or(|root| {
                    d.path.starts_with(root)
                        && diskard_core::artifacts::group(&d.path, self.home.as_deref())
                            .is_some_and(|(_, path)| path == root)
                })
        };
        let mut totals = vec![Total::default(); self.dirs.len()];
        let flat = q.flat && q.category != "Applications";
        let mut leaves = Vec::new();
        let mut matched = Total::default();
        let mut app_names = HashMap::new();
        let mut bundles = (q.category == "Applications").then_some(0usize);
        let mut parents = vec![false; self.dirs.len()];
        for (i, d) in self.dirs.iter().enumerate().rev() {
            parents[i] =
                q.search.is_empty() || d.path.to_string_lossy().to_lowercase().contains(&q.search);
            if included(d) {
                for f in &d.files {
                    if q.matches(f, self.name(f), parents[i], &d.path) {
                        if flat {
                            leaves.push((i, f));
                        }
                        totals[i].add(Total {
                            files: 1,
                            bytes: f.bytes,
                            modified: f.modified,
                        });
                    }
                }
            }
            let t = totals[i];
            if let Some(p) = d.parent {
                totals[p].add(t)
            } else {
                if t.files > 0 {
                    bundles = bundles.and_then(|count| {
                        *app_names.entry(d.path.file_name()).or_insert(0usize) += 1;
                        d.path
                            .extension()
                            .is_some_and(|ext| ext == "app")
                            .then_some(count + 1)
                    });
                }
                matched.add(t)
            }
        }
        let open = |i: usize| {
            let path = self.dirs[i].path.as_ref();
            if q.search.is_empty() {
                q.expanded.contains(path)
            } else {
                !q.collapsed.contains(path)
            }
        };
        let info = |e: Entry<'_>| match e {
            Entry::Folder(i) => totals[i],
            Entry::Leaf(_, f) => Total {
                files: 1,
                bytes: f.bytes,
                modified: f.modified,
            },
        };
        let path = |e: Entry<'_>| match e {
            Entry::Folder(i) => self.dirs[i].path.to_path_buf(),
            Entry::Leaf(i, f) => self.dirs[i].path.join(self.name(f)),
        };
        // Only retain the requested page (or closest visible ancestor's page)
        // and the page under construction, even when a search expands every row.
        let mut current = Vec::with_capacity(PAGE);
        let mut saved = Vec::with_capacity(PAGE);
        let mut count = 0usize;
        let mut target = q.page;
        let mut focus: Option<PathBuf> = None;
        let name = |entry| match entry {
            Entry::Folder(i) => self.dirs[i].path.file_name(),
            Entry::Leaf(_, f) => Some(self.name(f)),
        };
        // Start at the matching location instead of showing the entire home
        // directory chain. A grant may also start below the recognized root.
        let scoped: Vec<_> = q
            .group
            .as_ref()
            .map(|root| {
                self.dirs
                    .iter()
                    .enumerate()
                    .filter_map(|(i, d)| {
                        (d.path.as_ref() == root
                            || (d.parent.is_none() && d.path.starts_with(root)))
                        .then_some(i)
                    })
                    .collect()
            })
            .unwrap_or_default();
        let (page, visible) = if flat {
            // Partition references, then sort only the requested page. Avoid allocating
            // full paths for every file in a large category.
            let compare = |&(i, a): &(usize, &File), &(j, b): &(usize, &File)| {
                let order = match q.sort.as_str() {
                    "Name" => self.name(a).cmp(self.name(b)),
                    "Modified" => a.modified.cmp(&b.modified),
                    _ => a.bytes.cmp(&b.bytes),
                };
                (if q.ascending { order } else { order.reverse() })
                    .then_with(|| self.dirs[i].path.cmp(&self.dirs[j].path))
                    .then_with(|| self.name(a).cmp(self.name(b)))
            };
            count = leaves.len();
            if let Some(wanted) = &q.focus {
                if let Some(found) = leaves.iter().find(|&&(i, f)| {
                    wanted.parent() == Some(self.dirs[i].path.as_ref())
                        && wanted.file_name() == Some(self.name(f))
                }) {
                    target = leaves.iter().filter(|e| compare(e, found).is_lt()).count() / PAGE;
                    focus = Some(wanted.clone());
                }
            }
            let page = target.min(count.saturating_sub(1) / PAGE);
            let start = page * PAGE;
            if start > 0 {
                leaves.select_nth_unstable_by(start, compare);
            }
            let rest = &mut leaves[start..];
            if rest.len() > PAGE {
                rest.select_nth_unstable_by(PAGE, compare);
            }
            let slice = &mut rest[..PAGE.min(count - start)];
            slice.sort_unstable_by(compare);
            current.extend(slice.iter().map(|&(i, f)| (Entry::Leaf(i, f), 0)));
            (page, current)
        } else {
            let mut pending = vec![(None, 0usize)];
            // Build sibling lists only for expanded directories. Keep references until paging.
            while let Some((item, depth)) = pending.pop() {
                let mut entries = vec![];
                let children = match item {
                    None if q.group.is_some() => &scoped,
                    None => &self.roots,
                    Some(e) => {
                        let number = count / PAGE;
                        if current.len() == PAGE {
                            if target == number - 1 {
                                std::mem::swap(&mut saved, &mut current);
                            }
                            current.clear();
                        }
                        if let Some(wanted) = q.focus.as_deref() {
                            let candidate = match e {
                                Entry::Folder(i) => Some(self.dirs[i].path.as_ref()),
                                Entry::Leaf(i, f)
                                    if wanted.file_name() == Some(self.name(f))
                                        && wanted.parent() == Some(self.dirs[i].path.as_ref()) =>
                                {
                                    Some(wanted)
                                }
                                _ => None,
                            };
                            if let Some(p) = candidate {
                                if wanted.starts_with(p)
                                    && focus.as_ref().is_none_or(|old| p.starts_with(old))
                                {
                                    focus = Some(p.to_owned());
                                    target = number;
                                }
                            }
                        }
                        current.push((e, depth));
                        count += 1;
                        let Entry::Folder(i) = e else { continue };
                        if !open(i) {
                            continue;
                        }
                        let d = &self.dirs[i];
                        let include = included(d);
                        entries.extend(
                            d.files
                                .iter()
                                .filter(|f| {
                                    include && q.matches(f, self.name(f), parents[i], &d.path)
                                })
                                .map(|f| Entry::Leaf(i, f)),
                        );
                        &d.children
                    }
                };
                entries.extend(
                    children
                        .iter()
                        .filter(|&&i| totals[i].files > 0)
                        .copied()
                        .map(Entry::Folder),
                );
                entries.sort_unstable_by(|&a, &b| {
                    let (x, y) = (info(a), info(b));
                    let order = match q.sort.as_str() {
                        "Name" => name(a).cmp(&name(b)),
                        "Modified" => x.modified.cmp(&y.modified),
                        _ => x.bytes.cmp(&y.bytes),
                    };
                    (if q.ascending { order } else { order.reverse() }).then_with(|| {
                        if item.is_some() {
                            name(a).cmp(&name(b))
                        } else {
                            path(a).cmp(&path(b))
                        }
                    })
                });
                let next = depth + usize::from(item.is_some());
                pending.extend(entries.into_iter().rev().map(|e| (Some(e), next)));
            }
            let last = count.saturating_sub(1) / PAGE;
            let page = target.min(last);
            let visible = if page == last { current } else { saved };
            (page, visible)
        };
        let rows:Vec<_>=visible.iter().map(|&(e,depth)|{
            let t=info(e);
            let p=path(e);
            let (is_open,identity)=match e{
                Entry::Folder(i)=>(open(i),None),
                Entry::Leaf(_,f)=>(false,p.to_str().and_then(|_|f.modified.map(|s| format!("{}:{}:{}:{}:{}",f.device,f.inode,f.bytes,s,f.nanos)))),
            };
            json!({"namesake":depth == 0 && app_names.get(&p.file_name()).is_some_and(|n| *n > 1),"path":p.to_string_lossy(),"depth":depth,"folder":matches!(e,Entry::Folder(_)),"expanded":is_open,
                "bytes":t.bytes,"files":t.files,"modified":t.modified,"identity":identity})
        }).collect();
        json!({"bundles":bundles,"files":matched.files,"bytes":matched.bytes,"total":count,"page":page,"focus":focus.as_ref().map(|p|p.to_string_lossy()),"rows":rows})
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn bundle_pages_preserve_global_totals_and_namesakes() {
        let mut index = Index::default();
        let root = Path::new("/fixture");
        for app in 0..1000 {
            let path = root.join(format!("{app}/Editor.app/Contents"));
            for child in 0..100 {
                index.sample(
                    "Applications",
                    root,
                    &path.join(child.to_string()),
                    1,
                    1,
                    app * 100 + child,
                );
            }
        }
        index.finish();
        for page in [0, 9] {
            let start = std::time::Instant::now();
            let result = index
                .query(Query {
                    category: "Applications".into(),
                    flat: page == 9, // Files mode must never expose bundle internals.
                    page,
                    ..Query::default()
                })
                .unwrap();
            eprintln!(
                "100k indexed leaves, app page {page} in {:?}",
                start.elapsed()
            );
            assert_eq!(result["bundles"], 1000);
            assert_eq!(result["files"], 100_000);
            assert_eq!(result["page"], page);
            assert_eq!(result["rows"][99]["namesake"], true);
        }
    }

    #[test]
    fn bundle_counts_follow_matching_roots() {
        let mut index = Index::default();
        let root = Path::new("/root");
        let meta = std::fs::metadata("Cargo.toml").unwrap();
        for relative in ["A.app/a", "A.app/Helper.app/b", "other/A.app/c"] {
            index.record("Applications", root, &root.join(relative), &meta);
        }
        index.finish();
        for (search, count, files) in [
            ("", 2, 3),
            ("a.app", 2, 3),
            ("helper", 1, 1),
            ("missing", 0, 0),
        ] {
            let result = index
                .query(Query {
                    category: "Applications".into(),
                    search: search.into(),
                    ..Query::default()
                })
                .unwrap();
            assert_eq!(result["bundles"], count);
            if search.is_empty() {
                assert_eq!(result["rows"][0]["namesake"], true);
            }
            assert_eq!(result["files"], files);
        }
    }

    #[test]
    fn flat_files_rank_across_folders_and_keep_identity_and_focus() {
        let mut index = Index::default();
        let root = Path::new("/root");
        for i in 0..205 {
            index.sample(
                "Documents",
                root,
                &root.join(format!("Research/{i}/report.pdf")),
                34,
                2,
                i,
            );
        }
        index.sample(
            "Documents",
            root,
            &root.join("Downloads/guide.pdf"),
            43,
            1,
            300,
        );
        index.finish();
        let query = || Query {
            category: "Documents".into(),
            flat: true,
            ..Default::default()
        };
        let first = index.query(query()).unwrap();
        assert_eq!(first["rows"][0]["path"], "/root/Downloads/guide.pdf");
        assert_eq!(first["total"], 206);
        assert_eq!(first["bytes"], 205 * 34 + 43);
        let mut paths = HashSet::new();
        for page in 0..3 {
            let result = index.query(Query { page, ..query() }).unwrap();
            for row in result["rows"].as_array().unwrap() {
                assert_eq!(row["folder"], false);
                assert!(row["identity"].is_string());
                assert!(paths.insert(row["path"].clone()));
            }
        }
        assert_eq!(paths.len(), 206);
        let last = index
            .query(Query {
                ascending: true,
                focus: Some(root.join("Downloads/guide.pdf")),
                ..query()
            })
            .unwrap();
        assert_eq!(last["page"], 2);
        assert_eq!(last["rows"][5]["identity"], first["rows"][0]["identity"]);
        let filtered = index
            .query(Query {
                search: "downloads".into(),
                extension: ".PDF".into(),
                minimum: 40,
                ..query()
            })
            .unwrap();
        assert_eq!(filtered["files"], 1);
        assert_eq!(
            index
                .query(Query {
                    minimum: 100,
                    ..query()
                })
                .unwrap()["total"],
            0
        );
    }

    #[test]
    fn inventory_resumes_inside_a_large_directory() {
        let mut index = Index::default();
        let root = Path::new("/root");
        let meta = std::fs::metadata("Cargo.toml").unwrap();
        for i in 0..1025 {
            index.record("Documents", root, &root.join(format!("{i}.pdf")), &meta);
        }
        index.finish();
        let mut cursor = 0;
        let mut offset = 0;
        let mut paths = HashSet::new();
        for count in [512, 512, 1] {
            let result = index
                .query(Query {
                    inventory: true,
                    category: "Documents".into(),
                    page: cursor,
                    offset,
                    ..Query::default()
                })
                .unwrap();
            let rows = result["rows"].as_array().unwrap();
            assert_eq!(rows.len(), count);
            for row in rows {
                assert!(paths.insert(row["path"].as_str().unwrap().to_owned()));
            }
            cursor = result["page"].as_u64().unwrap() as usize;
            offset = result["offset"].as_u64().unwrap() as usize;
        }
        assert_eq!(cursor, index.0["Documents"].dirs.len());
    }

    #[test]
    fn compact_pages_preserve_boundaries_and_focus() {
        let mut index = Index::default();
        let meta = std::fs::metadata("Cargo.toml").unwrap();
        let root = Path::new("/root");
        // One folder plus 399 files gives exactly four full pages.
        for i in (1..400).rev() {
            index.record("Documents", root, &root.join(format!("{i:03}.txt")), &meta);
        }
        index.finish();
        let tree = &index.0["Documents"];
        assert_eq!(tree.lookup.capacity(), 0);
        assert_eq!(tree.names.len(), 399 * 7);
        let query = || Query {
            category: "Documents".into(),
            search: ".txt".into(),
            sort: "Name".into(),
            ascending: true,
            ..Query::default()
        };
        for page in 0..4 {
            let result = index.query(Query { page, ..query() }).unwrap();
            assert_eq!(result["total"], 400);
            let rows = result["rows"].as_array().unwrap();
            assert_eq!(rows.len(), PAGE);
            for (offset, row) in rows.iter().enumerate() {
                let i = PAGE * page + offset;
                if i == 0 {
                    assert_eq!(row["path"], "/root");
                } else {
                    assert_eq!(row["path"], format!("/root/{i:03}.txt"));
                    assert!(row["identity"].is_string());
                }
            }
        }
        for i in [99, 100, 199, 200, 300, 399] {
            let target = format!("/root/{i:03}.txt");
            let result = index
                .query(Query {
                    focus: Some(target.clone().into()),
                    ..query()
                })
                .unwrap();
            assert_eq!(result["page"], i / PAGE);
            assert_eq!(result["rows"][i % PAGE]["path"], target);
        }
        let empty = index
            .query(Query {
                search: "missing".into(),
                page: usize::MAX,
                ..query()
            })
            .unwrap();
        assert_eq!(empty["total"], 0);
        assert_eq!(empty["page"], 0);
        assert_eq!(empty["rows"], json!([]));
    }

    #[test]
    fn compact_names_preserve_bytes_and_disable_lossy_handoffs() {
        let mut index = Index::default();
        let meta = std::fs::metadata("Cargo.toml").unwrap();
        let root = Path::new("/root");
        for name in [
            OsStr::new("東京.txt"),
            OsStr::from_bytes(b"invalid-\xff.txt"),
        ] {
            index.record("Documents", root, &root.join(name), &meta);
        }
        index.finish();
        let tree = &index.0["Documents"];
        assert_eq!(
            tree.name(&tree.dirs[0].files[1]).as_bytes(),
            b"invalid-\xff.txt"
        );
        let result = index
            .query(Query {
                category: "Documents".into(),
                search: "invalid".into(),
                ..Query::default()
            })
            .unwrap();
        assert_eq!(result["files"], 1);
        assert_eq!(result["rows"][1]["path"], "/root/invalid-�.txt");
        assert!(result["rows"][1]["identity"].is_null());
    }
    #[test]
    fn search_and_focus_across_pages() {
        let mut index = Index::default();
        let m = std::fs::metadata("Cargo.toml").unwrap();
        for n in (100..=230).rev() {
            let path = format!("/root/page-{n}.txt");
            index.record("Documents", Path::new("/root"), Path::new(&path), &m);
        }
        index.finish();
        let query = || Query {
            category: "Documents".into(),
            search: "page".into(),
            sort: "Size".into(),
            ..Query::default()
        };
        let first = index.query(query()).unwrap();
        assert_eq!(first["total"], 132);
        assert_eq!(first["rows"][99]["path"], "/root/page-198.txt");
        let second = index
            .query(Query {
                focus: Some("/root/page-230.txt".into()),
                ..query()
            })
            .unwrap();
        assert_eq!(second["page"], 1);
        assert_eq!(second["rows"][0]["path"], "/root/page-199.txt");
        assert_eq!(second["rows"][31]["path"], second["focus"]);
        let ancestor = index
            .query(Query {
                page: 1,
                focus: Some("/root/lost.txt".into()),
                ..query()
            })
            .unwrap();
        assert_eq!(ancestor["focus"], "/root");
        assert_eq!(ancestor["page"], 0);
        assert_eq!(ancestor["rows"], first["rows"]);
        let narrowed = index
            .query(Query {
                page: 1,
                search: "PAGE-230".into(),
                ..query()
            })
            .unwrap();
        assert_eq!(narrowed["page"], 0);
        assert_eq!(narrowed["files"], 1);
        assert_eq!(narrowed["bytes"], m.len());
        index.0.get_mut("Documents").unwrap().dirs[0].files[0].modified = None;
        let dated = index
            .query(Query {
                before: Some(i64::MAX),
                ..query()
            })
            .unwrap();
        assert_eq!(dated["files"], 130);
    }
    #[test]
    fn synthetic_scale() {
        let mut index = Index::default();
        let m = std::fs::metadata("Cargo.toml").unwrap();
        let n = if std::env::var_os("DISKARD_SCALE").is_some() {
            1_200_000
        } else {
            125
        };
        for i in 0..n {
            let path = format!("/root/f{}/file{}.txt", i / 25, i);
            index.record("Documents", Path::new("/root"), Path::new(&path), &m);
        }
        index.finish();
        let start = std::time::Instant::now();
        let page = index
            .query(Query {
                category: "Documents".into(),
                search: "file".into(),
                page: 1,
                ..Query::default()
            })
            .unwrap();
        assert_eq!(page["files"], n);
        assert!(page["rows"].as_array().unwrap().len() <= 100);
        println!("query of {n} files took {:?}", start.elapsed());
        for page in [0, n / (2 * PAGE), (n - 1) / PAGE] {
            let start = std::time::Instant::now();
            let files = index
                .query(Query {
                    category: "Documents".into(),
                    flat: true,
                    page,
                    ..Query::default()
                })
                .unwrap();
            assert_eq!(files["total"], n);
            assert_eq!(files["page"], page);
            assert_eq!(
                files["rows"].as_array().unwrap().len(),
                PAGE.min(n - page * PAGE)
            );
            println!(
                "Individual files: {n} entries, page {page} in {:?}",
                start.elapsed()
            );
        }
    }
}
