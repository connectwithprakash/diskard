// Build the same immutable explorer index entirely from synthetic values.
use super::*;
use std::collections::{BTreeMap, HashSet};
use std::path::Path;

#[derive(serde::Deserialize)]
struct Sample {
    scope: String,
    removed: HashSet<String>,
    growth: u32,
    partial: bool,
}

fn library(sample: Sample) -> Option<(Index, serde_json::Value)> {
    let home = Path::new("/Sample Mac");
    let root = match sample.scope.as_str() {
        "/Sample Mac"
        | "/Sample Mac/Downloads"
        | "/Sample Mac/Empty"
        | "/Sample Mac/Documents/Cloud samples" => Path::new(&sample.scope),
        _ => return None,
    };
    let mut index = Index::default();
    let mut categories = BTreeMap::new();
    let mut groups: BTreeMap<&str, BTreeMap<PathBuf, (u64, u64)>> = BTreeMap::new();
    let mut suggestions = vec![];
    let mut total = 0u64;
    let mut count = 0u64;
    let mut id = 0u64;
    let mut add = |category: &'static str, name: &str, bytes: u64| {
        id += 1;
        let path = home.join(name);
        if !path.starts_with(root) || sample.removed.contains(path.to_str().unwrap()) {
            return;
        }
        let modified = 1_780_000_000 - id as i64 * 86400;
        index.sample(category, root, &path, bytes, modified, id);
        total += bytes;
        count += 1;
        let size = categories.entry(category).or_insert((0u64, 0u64));
        size.0 += 1;
        size.1 += bytes;
        let group = if category == "Applications" {
            path.ancestors()
                .find(|p| p.extension().is_some_and(|e| e == "app"))
                .unwrap()
        } else if category == "Other" {
            explorer::other_location(path.parent().unwrap(), Some(home))
        } else {
            path.parent().unwrap()
        };
        let sum = groups
            .entry(category)
            .or_default()
            .entry(group.to_owned())
            .or_default();
        sum.0 += 1;
        sum.1 += bytes;
        if name.starts_with(".npm/") {
            suggestions.push(json!({"path":path,"bytes":bytes,"files":1,"folder":false,"expanded":false,"depth":0,"modified":modified,"identity":format!("0:{id}:{bytes}:{modified}:0")}));
        }
    };
    add(
        "Documents",
        "Downloads/Notes.txt",
        7 + u64::from(sample.growth) * 1_000_000,
    );
    add("Documents", "Downloads/Field guide.pdf", 42_500_000);
    add("Documents", "Projects/Notes.txt", 350_000);
    add(
        "Archives & installers",
        "Downloads/Studio installer.dmg",
        2_100_000_000,
    );
    add(
        "Archives & installers",
        "Downloads/Workshop.zip",
        650_000_000,
    );
    add(
        "Applications",
        "Applications/Studio.app/Contents/MacOS/Studio",
        7_800_000_000,
    );
    add(
        "Applications",
        "Applications/Sketchbook.app/Contents/MacOS/Sketchbook",
        2_200_000_000,
    );
    add("Photos & video", "Movies/Summer trip.mov", 12_000_000_000);
    add("Photos & video", "Pictures/Lake.jpg", 8_000_000);
    add(
        "Other",
        "Library/Application Support/MobileSync/Backup/Phone/data",
        5_100_000_000,
    );
    add(
        "Caches",
        "Library/Caches/com.apple.Safari/cache.db",
        1_300_000_000,
    );
    add("Other", "Library/Logs/Studio/session.log", 35_000_000);
    add(
        "Developer",
        "Library/Developer/Xcode/DerivedData/Atlas-aaaaaaaaaaaaaaaaaaaaaaaaaaaa/Build/Atlas.o",
        3_500_000_000,
    );
    add("Developer","Library/Developer/Xcode/DerivedData/Atlas-aaaaaaaaaaaaaaaaaaaaaaaaaaaa/SourcePackages/Edited.swift",15_000);
    add(
        "Developer",
        "Library/Containers/com.docker.docker/Data/vms/0/Docker.raw",
        6_800_000_000,
    );
    add(
        "AI models",
        ".ollama/models/blobs/model.gguf",
        4_300_000_000,
    );
    for (ch, bytes) in [('a', 2_000_000_000), ('b', 850_000_000)] {
        add(
            "Caches",
            &format!(
                ".npm/_cacache/content-v2/sha512/aa/bb/{}",
                ch.to_string().repeat(124)
            ),
            bytes,
        );
    }
    for n in 1..=225 {
        add(
            "Documents",
            &format!("Documents/Research/Field notes from the northern coast - edition {n:03}.pdf"),
            if n <= 3 { 300_000 } else { n * 150_000 },
        );
    }
    // Keep the standard Sample Mac totals and historical fixture IDs stable.
    if sample.scope == "/Sample Mac/Documents/Cloud samples" {
        for name in ["Local", "Downloaded", "Online only"] {
            add(
                "Documents",
                &format!("Documents/Cloud samples/{name}.txt"),
                1024,
            );
        }
    }
    let artifacts = index.artifacts(Some(home));
    index.finish();
    let categories: BTreeMap<_, _> = categories
        .into_iter()
        .map(|(key, (files, bytes))| (key, json!({"files":files,"bytes":bytes})))
        .collect();
    let breakdown:BTreeMap<_,_>=groups.into_iter().map(|(key,rows)|{
        let mut rows:Vec<_>=rows.into_iter().collect();
        rows.sort_by_key(|r|std::cmp::Reverse(r.1.1));
        (key,rows.into_iter().map(|(path,(files,bytes))|json!({"path":path,"size":{"bytes":bytes,"files":files}})).collect::<Vec<_>>())
    }).collect();
    let (issues, reasons) = if sample.partial {
        (
            vec!["/Sample Mac/Private · Simulated access denied"],
            json!({"Limited access":1}),
        )
    } else {
        (vec![], json!({}))
    };
    Some((
        index,
        json!({"categories":categories,"breakdown":breakdown,"files":count,"bytes":total,"links":0,"skipped":issues.len(),"issues":issues,"reasons":reasons,"usersSkipped":false,"cancelled":false,"complete":!sample.partial,"volumes":1,"capacity":100000000000u64,"available":40000000000u64,"artifacts":artifacts,"suggestions":suggestions}),
    ))
}

/// # Safety
/// Request must be a NUL-terminated JSON string and output a writable index pointer.
#[no_mangle]
pub unsafe extern "C" fn diskard_demo(
    request: *const c_char,
    output: *mut *mut Index,
) -> *mut c_char {
    std::panic::catch_unwind(|| {
        let sample = serde_json::from_slice(unsafe { CStr::from_ptr(request) }.to_bytes()).ok()?;
        let (index, report) = library(sample)?;
        let result = CString::new(report.to_string()).ok()?;
        unsafe {
            *output = Box::into_raw(Box::new(index));
        }
        Some(result.into_raw())
    })
    .ok()
    .flatten()
    .unwrap_or(std::ptr::null_mut())
}
