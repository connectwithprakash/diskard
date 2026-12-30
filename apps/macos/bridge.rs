#![cfg(unix)]
mod explorer;
use diskard_core::{inventory, planning::Suggestions};

#[derive(serde::Deserialize)]
struct Request {
    roots: Vec<PathBuf>,
    home: Option<PathBuf>,
    uid: u32,
    now: i64,
}
use explorer::Index;
use serde_json::json;
use std::ffi::{c_char, c_void, CStr, CString};
use std::path::PathBuf;

/// # Safety
/// paths is a valid NUL-terminated JSON request object. Context and callback must
/// remain valid until return. output points to writable storage for one index. The callback executes on the scanning thread.
#[no_mangle]
pub unsafe extern "C" fn diskard_scan(
    paths: *const c_char,
    output: *mut *mut Index,
    context: *mut c_void,
    progress: extern "C" fn(*mut c_void, u64) -> bool,
) -> *mut c_char {
    std::panic::catch_unwind(|| {
        let Request{roots,home,uid,now}: Request =
            serde_json::from_slice(unsafe { CStr::from_ptr(paths) }.to_bytes()).ok()?;
        let mut candidates=Suggestions::new(home.as_deref(),uid,now);
        let mut index=Index::default();
        let r=inventory::scan_for_home(&roots,home.as_deref(), |s|progress(context,s.visited), |key,root,path,m|{candidates.record(path,m);index.record(key,root,path,m)});
        let artifacts=index.artifacts(home.as_deref());
        index.finish();
        let suggestions:Vec<_>=candidates.entries().map(|(bytes,path,identity,modified)|json!({
            "bytes":bytes,"path":path,"identity":identity,"modified":modified,"folder":false,"expanded":false,"depth":0,"files":1
        })).collect();
        let issues: Vec<_> = r
            .skipped
            .iter()
            .take(100)
            .map(|(p, e)| format!("{} · {}", p.display(), e))
            .collect();
        let mut breakdown = serde_json::Map::new();
        for (name, groups) in &r.groups {
            // Reconcile every contributor before trimming the UI response.
            let total = r.categories.get(name)?;
            if groups.values().map(|g| g.bytes).sum::<u64>() != total.bytes
                || groups.values().map(|g| g.files).sum::<u64>() != total.files
            {
                return None;
            }
            let mut locations = std::collections::HashMap::<PathBuf, inventory::CategorySize>::new();
            let groups = if *name == "Other" {
                for (dir, size) in groups {
                    let root = explorer::other_location(dir, home.as_deref());
                    let entry = locations.entry(root.into()).or_default();
                    entry.bytes += size.bytes;
                    entry.files += size.files;
                }
                &locations
            } else { groups };
            let mut ranked: Vec<_> = groups.iter().collect();
            let compare = |a: &(&PathBuf, &inventory::CategorySize),
                           b: &(&PathBuf, &inventory::CategorySize)| {
                b.1.bytes.cmp(&a.1.bytes).then_with(|| a.0.cmp(b.0))
            };
            if ranked.len() > 100 {
                ranked.select_nth_unstable_by(100, compare);
                ranked.truncate(100);
            }
            ranked.sort_unstable_by(compare);
            let rows: Vec<_> = ranked.into_iter()
                .map(|(p, g)| json!({"path":p.to_string_lossy(),"size":g}))
                .collect();
            breakdown.insert(name.to_string(), json!(rows));
        }
        let mut reasons = std::collections::BTreeMap::new();
        for (_,reason) in &r.skipped {
            let label = if reason.contains("os error 1)") || reason.contains("os error 13)") {
                "Access denied"
            } else if reason.contains("nested volume") {
                "Other volumes"
            } else if reason.contains("os error 2)") || reason.contains("changed") {
                "Missing or changed"
            } else { "Other scan issues" };
            *reasons.entry(label).or_insert(0usize) += 1;
        }
        let volume = r.volumes.first();
        let report = json!({
          "artifacts":artifacts,"suggestions":suggestions,"breakdown":breakdown,"reasons":reasons,"files":r.files, "bytes":r.logical_bytes, "categories":r.categories,
          "links":r.links_excluded,"issues":issues,"skipped":r.skipped.len(),
          "cancelled":r.cancelled,"complete":r.complete(),
          "capacity":volume.map(|v|v.total_bytes),"available":volume.map(|v|v.available_bytes),
          "usersSkipped":r.skipped.iter().any(|(p, _)| p == std::path::Path::new("/Users")),
          "volumes":r.volumes.len()
        });
        let summary=CString::new(report.to_string()).ok()?;
        unsafe { *output=Box::into_raw(Box::new(index)); }
        Some(summary.into_raw())
    })
    .ok()
    .flatten()
    .unwrap_or(std::ptr::null_mut())
}

/// # Safety
/// Pass a live result of diskard_scan exactly once.
#[no_mangle]
pub unsafe extern "C" fn diskard_free(report: *mut c_char) {
    if !report.is_null() {
        drop(unsafe { CString::from_raw(report) })
    }
}

/// # Safety
/// index is live throughout this call and query is NUL-terminated JSON.
#[no_mangle]
pub unsafe extern "C" fn diskard_page(index: *const Index, query: *const c_char) -> *mut c_char {
    std::panic::catch_unwind(|| {
        let q = serde_json::from_slice(unsafe { CStr::from_ptr(query) }.to_bytes()).ok()?;
        let page = unsafe { &*index }.query(q)?;
        CString::new(page.to_string()).ok().map(CString::into_raw)
    })
    .ok()
    .flatten()
    .unwrap_or(std::ptr::null_mut())
}

/// # Safety
/// Pass an owned index once, after all queries have finished.
#[no_mangle]
pub unsafe extern "C" fn diskard_drop_index(index: *mut Index) {
    if !index.is_null() {
        drop(unsafe { Box::from_raw(index) })
    }
}

mod demo;
