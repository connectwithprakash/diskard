//! Read-only evidence for a small, bounded list of npm cache candidates.
use std::{
    cmp::Reverse,
    collections::BinaryHeap,
    fs::Metadata,
    os::unix::fs::MetadataExt,
    path::{Path, PathBuf},
};

pub struct Suggestions {
    base: Option<PathBuf>,
    cutoff: i64,
    uid: u32,
    largest: BinaryHeap<Reverse<(u64, PathBuf, String, i64)>>,
}

fn digest_part(name: &std::ffi::OsStr, len: usize) -> bool {
    name.len() == len
        && name
            .as_encoded_bytes()
            .iter()
            .all(|c| matches!(c,b'0'..=b'9'|b'a'..=b'f'))
}

impl Suggestions {
    pub fn new(home: Option<&Path>, uid: u32, now: i64) -> Self {
        Self {
            base: home
                .filter(|p| p.is_absolute() && p.parent().is_some())
                .map(|p| p.join(".npm/_cacache/content-v2/sha512")),
            uid,
            cutoff: now.saturating_sub(30 * 86400),
            largest: BinaryHeap::new(),
        }
    }
    pub fn record(&mut self, path: &Path, m: &Metadata) {
        let Some(base) = &self.base else { return };
        // Reject unrelated paths before walking their components. The shortest
        // possible suffix is /aa/bb/ followed by 124 hex characters.
        if path.as_os_str().len() < base.as_os_str().len() + 131
            || !path.file_name().is_some_and(|n| digest_part(n, 124))
        {
            return;
        }
        let Ok(relative) = path.strip_prefix(base) else {
            return;
        };
        let mut parts = relative.iter();
        if !parts.next().is_some_and(|s| digest_part(s, 2))
            || !parts.next().is_some_and(|s| digest_part(s, 2))
            || parts.count() != 1
            || !m.is_file()
            || m.uid() != self.uid
            || m.nlink() != 1
            || m.len() == 0
            || m.modified().is_err()
            || m.accessed().is_err()
            || m.mtime() <= 0
            || m.atime() <= 0
            || m.mtime().max(m.atime()) > self.cutoff
            || path.to_str().is_none()
        {
            return;
        }
        // The scanner already deduplicates paths. Only build an identity and
        // own the path when the entry can displace the current smallest row.
        if self.largest.len() == 100 {
            let Reverse((bytes, existing, _, _)) = self.largest.peek().unwrap();
            if (m.len(), path) <= (*bytes, existing.as_path()) {
                return;
            }
            self.largest.pop();
        }
        let token = format!(
            "{}:{}:{}:{}:{}",
            m.dev(),
            m.ino(),
            m.len(),
            m.mtime(),
            m.mtime_nsec()
        );
        self.largest
            .push(Reverse((m.len(), path.into(), token, m.mtime())));
    }
    pub fn entries(self) -> impl Iterator<Item = (u64, PathBuf, String, i64)> {
        self.largest.into_sorted_vec().into_iter().map(|v| v.0)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn exact_layout_age_owner_and_bound() {
        let m = std::fs::metadata("Cargo.toml").unwrap();
        let now = m.atime().max(m.mtime()) + 30 * 86400;
        let home = Path::new("/Users/test");
        let path = |n| home.join(format!(".npm/_cacache/content-v2/sha512/ab/00/{n:0124x}"));
        for (uid, time) in [(m.uid(), now - 1), (m.uid() + 1, now)] {
            let mut rejected = Suggestions::new(Some(home), uid, time);
            rejected.record(&path(0), &m);
            assert_eq!(rejected.entries().count(), 0);
        }
        let mut candidates = Suggestions::new(Some(home), m.uid(), now);
        candidates.record(&home.join("Caches").join("a".repeat(124)), &m);
        candidates.record(&path(1).with_file_name("g".repeat(124)), &m);
        assert!(candidates.largest.is_empty());
        for i in 0..101 {
            candidates.record(&path(i), &m);
        }
        let paths: Vec<_> = candidates.entries().map(|(_, p, _, _)| p).collect();
        assert_eq!(paths, (1..=100).rev().map(path).collect::<Vec<_>>());
        let mut reverse = Suggestions::new(Some(home), m.uid(), now);
        for i in (0..101).rev() {
            reverse.record(&path(i), &m);
        }
        assert_eq!(
            reverse.entries().map(|(_, p, _, _)| p).collect::<Vec<_>>(),
            paths
        );
    }
}
