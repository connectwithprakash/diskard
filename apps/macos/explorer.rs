//! Immutable per-scan index. File names share their containing directory.
//! Only one visible page crosses the bridge. Nothing is written to disk.
use serde::Deserialize;
use serde_json::{json, Value};
use std::{
    collections::{HashMap, HashSet},
    ffi::OsString,
    fs::Metadata,
    os::unix::fs::MetadataExt,
    path::{Path, PathBuf},
    sync::Arc,
};

#[derive(Default)]
pub struct Index(HashMap<&'static str, Tree>);

#[derive(Default)]
struct Tree {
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
    name: OsString,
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

impl Tree {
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
        let Some(name) = path.file_name() else { return };
        let tree = self.0.entry(category).or_default();
        let parent = path.parent().unwrap_or(path);
        let base = if category == "Applications" {
            parent
                .ancestors()
                .filter(|p| p.extension().is_some_and(|e| e == "app"))
                .last()
                .unwrap_or(root)
        } else {
            root
        };
        let i = tree.directory(
            parent,
            if parent.starts_with(base) {
                base
            } else {
                parent
            },
        );
        tree.dirs[i].files.push(File {
            name: name.into(),
            bytes: m.len(),
            modified: m.modified().ok().map(|_| m.mtime()),
            nanos: m.mtime_nsec(),
            device: m.dev(),
            inode: m.ino(),
        });
    }

    pub fn query(&self, mut q: Query) -> Option<Value> {
        let tree = self.0.get(q.category.as_str())?;
        q.search = q.search.trim().to_lowercase();
        q.extension = q.extension.trim().trim_start_matches('.').to_lowercase();
        Some(tree.page(&q))
    }
}

impl Query {
    fn matches(&self, f: &File, parent_match: bool) -> bool {
        f.bytes >= self.minimum
            && self
                .before
                .is_none_or(|limit| f.modified.is_some_and(|t| t <= limit))
            && (self.extension.is_empty()
                || Path::new(&f.name)
                    .extension()
                    .is_some_and(|e| e.to_string_lossy().to_lowercase() == self.extension))
            && (parent_match
                || f.name
                    .to_string_lossy()
                    .to_lowercase()
                    .contains(&self.search))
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
        let mut totals = vec![Total::default(); self.dirs.len()];
        let mut matched = Total::default();
        let mut parents = vec![false; self.dirs.len()];
        for (i, d) in self.dirs.iter().enumerate().rev() {
            parents[i] =
                q.search.is_empty() || d.path.to_string_lossy().to_lowercase().contains(&q.search);
            for f in &d.files {
                if q.matches(f, parents[i]) {
                    totals[i].add(Total {
                        files: 1,
                        bytes: f.bytes,
                        modified: f.modified,
                    });
                }
            }
            let t = totals[i];
            if let Some(p) = d.parent {
                totals[p].add(t)
            } else {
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
            Entry::Leaf(i, f) => self.dirs[i].path.join(&f.name),
        };
        let mut visible = Vec::new();
        let mut pending = vec![(None, 0usize)];
        // Build sibling lists only for expanded directories. Keep references until paging.
        while let Some((item, depth)) = pending.pop() {
            let mut entries = vec![];
            let children = match item {
                None => &self.roots,
                Some(e) => {
                    visible.push((e, depth));
                    let Entry::Folder(i) = e else { continue };
                    if !open(i) {
                        continue;
                    }
                    let d = &self.dirs[i];
                    entries.extend(
                        d.files
                            .iter()
                            .filter(|f| q.matches(f, parents[i]))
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
                    "Name" => path(a).file_name().cmp(&path(b).file_name()),
                    "Modified" => x.modified.cmp(&y.modified),
                    _ => x.bytes.cmp(&y.bytes),
                };
                (if q.ascending { order } else { order.reverse() })
                    .then_with(|| path(a).cmp(&path(b)))
            });
            let next = depth + usize::from(item.is_some());
            pending.extend(entries.into_iter().rev().map(|e| (Some(e), next)));
        }
        let mut page = q.page.min(visible.len().saturating_sub(1) / PAGE);
        let mut focus = None;
        if let Some(wanted) = &q.focus {
            for ancestor in wanted.ancestors() {
                if let Some(at) = visible.iter().position(|&(e, _)| path(e) == ancestor) {
                    page = at / PAGE;
                    focus = Some(ancestor.to_string_lossy());
                    break;
                }
            }
        }
        let rows:Vec<_>=visible.iter().skip(page*PAGE).take(PAGE).map(|&(e,depth)|{
            let t=info(e);
            let p=path(e);
            let (is_open,identity)=match e{
                Entry::Folder(i)=>(open(i),None),
                Entry::Leaf(_,f)=>(false,p.to_str().and_then(|_|f.modified.map(|s| format!("{}:{}:{}:{}:{}",f.device,f.inode,f.bytes,s,f.nanos)))),
            };
            json!({"path":p.to_string_lossy(),"depth":depth,"folder":matches!(e,Entry::Folder(_)),"expanded":is_open,
                "bytes":t.bytes,"files":t.files,"modified":t.modified,"identity":identity})
        }).collect();
        json!({"files":matched.files,"bytes":matched.bytes,"total":visible.len(),"page":page,"focus":focus,"rows":rows})
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn search_and_focus_across_pages() {
        let mut index = Index::default();
        let m = std::fs::metadata("Cargo.toml").unwrap();
        for n in (100..=230).rev() {
            let path = format!("/root/page-{n}.txt");
            index.record("Documents", Path::new("/root"), Path::new(&path), &m);
        }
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
    }
}
