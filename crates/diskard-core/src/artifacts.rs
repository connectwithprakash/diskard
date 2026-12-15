//! Path evidence for inspection only. Never grants permission to move a file.
use std::path::Path;

pub fn group<'a>(dir: &'a Path, home: Option<&Path>) -> Option<(&'static str, &'a Path)> {
    fn prefix(p: &Path, count: usize) -> Option<&Path> {
        let mut iter = p.components();
        for _ in 0..count {
            iter.next()?;
        }
        p.ancestors().nth(iter.count())
    }
    if dir.starts_with("/System/Library") {
        return Some(("system", prefix(dir, 3)?));
    }
    if dir.starts_with("/Library/Logs") {
        return Some(("managedLogs", prefix(dir, 3)?));
    }
    if dir.starts_with("/Library/Caches") {
        return Some(("managedCache", prefix(dir, 3)?));
    }
    let home = home?;
    let relative = dir.strip_prefix(home).ok()?;
    let n = home.components().count();
    for (base, kind, child) in [
        ("Library/Developer/Xcode/DerivedData", "xcode", true),
        (
            "Library/Application Support/MobileSync/Backup",
            "backup",
            false,
        ),
        ("Library/Containers/com.docker.docker/Data", "docker", false),
        ("Library/Group Containers/group.com.docker", "docker", false),
        (".ollama/models", "ollama", false),
        (".npm/_cacache", "npm", false),
        ("Library/Caches", "cache", true),
        ("Library/Logs", "logs", true),
    ] {
        if let Ok(rest) = relative.strip_prefix(base) {
            if kind == "xcode"
                && rest
                    .iter()
                    .skip(1)
                    .take(2)
                    .eq([std::ffi::OsStr::new("Logs"), std::ffi::OsStr::new("Build")])
            {
                return Some(("buildLogs", prefix(dir, n + 7)?));
            }
            let direct = child && rest.as_os_str().is_empty();
            let length = n + Path::new(base).components().count() + usize::from(child && !direct);
            return Some((if direct { "unknown" } else { kind }, prefix(dir, length)?));
        }
    }
    None
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn anchored_and_distinct() {
        let home = Some(Path::new("/Users/me"));
        let g = |p: &'static str| group(Path::new(p), home);
        assert_eq!(
            g("/Users/me/Library/Caches/com.apple.Safari/x"),
            Some((
                "cache",
                Path::new("/Users/me/Library/Caches/com.apple.Safari")
            ))
        );
        assert_eq!(
            g("/Users/me/Library/Caches"),
            Some(("unknown", Path::new("/Users/me/Library/Caches")))
        );
        assert_ne!(
            g("/Users/me/Library/Developer/Xcode/DerivedData/Twin-a/Build"),
            g("/Users/me/Library/Developer/Xcode/DerivedData/Twin-b/Build")
        );
        assert_eq!(g("/Users/me/mock/Library/Logs/X"), None);
        assert_eq!(g("/Users/other/.ollama/models"), None);
        assert_eq!(g("/Users/me/.ollama/models/blobs").unwrap().0, "ollama");
        assert_eq!(
            g("/Users/me/Library/Containers/com.docker.docker/Data/vms/0")
                .unwrap()
                .0,
            "docker"
        );
        assert_eq!(g("/System/Library/CoreServices").unwrap().0, "system");
        assert_eq!(
            g("/Users/me/Library/Application Support/MobileSync/Backup/device")
                .unwrap()
                .0,
            "backup"
        );
    }
}
