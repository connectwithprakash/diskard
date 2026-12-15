#![cfg(unix)]
use diskard_core::inventory;
use serde_json::json;
use std::ffi::{c_char, c_void, CStr, CString};
use std::path::PathBuf;

/// # Safety
/// paths is a valid NUL-terminated JSON array. Context and callback must
/// remain valid until return. The callback executes on the scanning thread.
#[no_mangle]
pub unsafe extern "C" fn diskard_scan(
    paths: *const c_char,
    context: *mut c_void,
    progress: extern "C" fn(*mut c_void, u64) -> bool,
) -> *mut c_char {
    std::panic::catch_unwind(|| {
        let roots: Vec<PathBuf> =
            serde_json::from_slice(unsafe { CStr::from_ptr(paths) }.to_bytes()).ok()?;
        let r = inventory::scan(&roots, |s| progress(context, s.visited));
        let issues: Vec<_> = r
            .skipped
            .iter()
            .take(100)
            .map(|(p, e)| format!("{} · {}", p.display(), e))
            .collect();
        let volume = r.volumes.first();
        let report = json!({
          "files":r.files, "bytes":r.logical_bytes, "categories":r.categories,
          "links":r.links_excluded,"issues":issues,"skipped":r.skipped.len(),
          "cancelled":r.cancelled,"complete":r.complete(),
          "capacity":volume.map(|v|v.total_bytes),"available":volume.map(|v|v.available_bytes),
          "usersSkipped":r.skipped.iter().any(|(p, _)| p == std::path::Path::new("/Users")),
          "volumes":r.volumes.len()
        });
        CString::new(report.to_string()).ok().map(CString::into_raw)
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
