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
    // APFS may enumerate the Data volume first. Preserve the observed path for
    // scoped inspection, without translating it into a different access grant.
    for base in [
        "/System/Volumes/Data/System/Library/AssetsV2/com_apple_MobileAsset_iOSSimulatorRuntime",
        "/System/Volumes/Data/System/Library/AssetsV2/com_apple_MobileAsset_watchOSSimulatorRuntime",
        "/System/Volumes/Data/Library/Developer/CoreSimulator",
        "/System/Library/AssetsV2/com_apple_MobileAsset_iOSSimulatorRuntime",
        "/System/Library/AssetsV2/com_apple_MobileAsset_watchOSSimulatorRuntime",
        "/Library/Developer/CoreSimulator",
    ] {
        if dir.starts_with(base) {
            return Some((
                "simulator",
                prefix(dir, Path::new(base).components().count())?,
            ));
        }
    }
    for (base, kind) in [
        ("/System/Volumes/Data/System/Library", "system"),
        ("/System/Volumes/Data/Library/Logs", "managedLogs"),
        ("/System/Volumes/Data/Library/Caches", "managedCache"),
    ] {
        if dir.starts_with(base) {
            return Some((kind, prefix(dir, Path::new(base).components().count())?));
        }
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
    if let Ok(projects) = relative.strip_prefix("Developer") {
        let mut parts = projects.iter();
        if parts.next().is_some()
            && parts.next() == Some("target".as_ref())
            && parts.next() == Some("debug".as_ref())
        {
            return Some(("rustDebug", prefix(dir, n + 4)?));
        }
    }
    for (base, kind, child) in [
        ("Library/Developer/Xcode/DerivedData", "xcode", true),
        (
            "Library/Application Support/MobileSync/Backup",
            "backup",
            false,
        ),
        ("Library/Containers/com.docker.docker/Data", "docker", false),
        ("Library/Group Containers/group.com.docker", "docker", false),
        ("Library/Developer/CoreSimulator", "simulator", false),
        (
            "Library/Developer/Xcode/iOS DeviceSupport",
            "deviceSupport",
            false,
        ),
        (".hermes/cache", "hermesCache", true),
        (".hermes/installs", "hermesInstall", false),
        (".hermes/hermes-agent", "hermesInstall", false),
        (".hermes/tools", "hermesInstall", false),
        (".cache/uv", "uv", false),
        (".cache/pip", "pip", false),
        ("Library/Caches/pip", "pip", false),
        ("Library/Caches/uv", "uv", false),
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
            return Some((
                if direct && kind != "hermesCache" {
                    "unknown"
                } else {
                    kind
                },
                prefix(dir, length)?,
            ));
        }
    }
    None
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn simulator_firmlinks_keep_the_observed_root() {
        for prefix in ["", "/System/Volumes/Data"] {
            for path in [
                "/Library/Developer/CoreSimulator",
                "/System/Library/AssetsV2/com_apple_MobileAsset_iOSSimulatorRuntime",
                "/System/Library/AssetsV2/com_apple_MobileAsset_watchOSSimulatorRuntime",
            ] {
                let dir = std::path::PathBuf::from(format!("{prefix}{path}"));
                assert_eq!(
                    group(&dir.join("Images"), None),
                    Some(("simulator", dir.as_path()))
                );
                assert_ne!(
                    group(Path::new(&format!("{prefix}{path}Backup")), None).map(|x| x.0),
                    Some("simulator")
                );
            }
        }
    }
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
        assert_eq!(g("/Users/me/Library/Caches/pip/wheels").unwrap().0, "pip");
        assert_eq!(g("/Users/me/Library/Caches/uv/archive-v0").unwrap().0, "uv");
        assert_eq!(g("/Users/me/Library/Caches/pip-old").unwrap().0, "cache");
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
