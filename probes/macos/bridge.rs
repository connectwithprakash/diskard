#![cfg(unix)]

use diskard_core::inventory;
use std::ffi::{c_char, CStr, OsStr};
use std::os::unix::ffi::OsStrExt;
use std::path::PathBuf;

#[repr(C)]
#[derive(Default)]
pub struct ProbeResult {
    files: u64,
    logical: u64,
    skipped: u64,
    total: u64,
    available: u64,
    allocated: u64,
    cancelled: bool,
    complete: bool,
    allocation_known: bool,
}

/// Run an in-process scan without retaining Swift-owned memory.
///
/// # Safety
/// Both paths must be valid NUL-terminated strings for this call (extra may
/// be null). The progress function must remain valid and must not unwind.
#[no_mangle]
pub unsafe extern "C" fn diskard_probe(
    root: *const c_char,
    extra: *const c_char,
    generation: u64,
    progress: extern "C" fn(u64, u64) -> bool,
) -> ProbeResult {
    std::panic::catch_unwind(|| {
        let paths: Vec<_> = [root, extra]
            .into_iter()
            .filter(|path| !path.is_null())
            .map(|path| {
                let bytes = unsafe { CStr::from_ptr(path) }.to_bytes();
                PathBuf::from(OsStr::from_bytes(bytes))
            })
            .collect();
        let result = inventory::scan(&paths, |state| progress(generation, state.visited));
        let volume = result.volumes.first();
        ProbeResult {
            files: result.files,
            logical: result.logical_bytes,
            skipped: result.skipped.len() as u64,
            total: volume.map_or(0, |v| v.total_bytes),
            available: volume.map_or(0, |v| v.available_bytes),
            allocated: result.allocated_bytes.unwrap_or_default(),
            allocation_known: result.allocated_bytes.is_some(),
            cancelled: result.cancelled,
            complete: result.complete(),
        }
    })
    .unwrap_or_default()
}
