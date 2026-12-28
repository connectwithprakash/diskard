import AppKit

let fm = FileManager.default
func report(_ message: String) {
  print(message)
  fflush(stdout)
}
func check(_ condition: Bool, _ message: String) {
  guard condition else {
    report("FAIL " + message)
    exit(1)
  }
  report("OK " + message)
}

// Only the main queue reads or modifies UI state.
final class Progress {
  var active: UInt64 = 1
  var visited: UInt64 = 0
  func receive(_ generation: UInt64, _ count: UInt64) -> Bool {
    guard generation == active else { return false }
    visited = count
    return true
  }
}
let state = Progress()
func progress(_ generation: UInt64, _ count: UInt64) -> Bool {
  DispatchQueue.main.sync {
    guard state.receive(generation, count) else { return false }
    if generation == 1 && count >= 128 {
      state.active = 2
      return false
    }
    return true
  }
}

func validateBridge(_ root: URL, denied: URL) {
  let stopped = diskard_probe(root.path, nil, 1, progress)
  check(stopped.cancelled && !stopped.complete, "A05 cancelled from main queue")
  let restarted = diskard_probe(root.path, nil, 2, progress)
  check(
    restarted.complete && restarted.files == 1025 && restarted.logical == 1060,
    "A05 restarted and measured 1025 files (1060 bytes)")
  let volume = try? fm.attributesOfFileSystem(forPath: root.path)
  let total = (volume?[.systemSize] as? NSNumber)?.uint64Value
  check(
    restarted.total > 0 && restarted.total == total && restarted.available <= restarted.total,
    "A03 volume capacity matches Foundation")
  check(restarted.allocation_known, "A03 allocated size estimate present")
  DispatchQueue.main.sync {
    let count = state.visited
    check(
      count > 0 && !state.receive(1, 999) && state.visited == count,
      "A05 stale event rejected")
  }
  let partial = diskard_probe(root.path, denied.path, 2, progress)
  check(
    !partial.complete && partial.skipped == 1 && partial.files == 1025,
    "A01 Rust reports partial coverage")
}

class Probe: NSObject, NSApplicationDelegate {
  func application(_ application: NSApplication, open urls: [URL]) {
    guard urls.count == 1, let root = urls.first,
      ["granted", "denied"].contains(root.lastPathComponent),
      root.deletingLastPathComponent().lastPathComponent.hasPrefix("diskard-probe."),
      root.deletingLastPathComponent().deletingLastPathComponent().path == "/private/tmp"
    else { exit(1) }
    DispatchQueue.global(qos: .userInitiated).async { self.verify(root) }
  }

  func verify(_ root: URL) {
    do {
      let names = try fm.contentsOfDirectory(atPath: root.path)
      guard names.count == 2, names.contains("load"),
        let name = names.first(where: { $0.hasSuffix(".txt") }),
        let id = UUID(uuidString: String(name.dropLast(4))), name == id.uuidString + ".txt"
      else {
        report("FAIL fixture")
        exit(1)
      }
      let item = root.appendingPathComponent(name)
      let expected = Data(id.uuidString.utf8)
      check(fm.contents(atPath: item.path) == expected, "granted read")
      let second = root.lastPathComponent == "denied"
      let other = root.deletingLastPathComponent().appendingPathComponent(
        second ? "granted" : "denied")
      let neighbor = other.appendingPathComponent(name)
      check(!fm.isReadableFile(atPath: neighbor.path), "sibling denied")
      validateBridge(root, denied: other)
      if second {
        do {
          try fm.trashItem(at: neighbor, resultingItemURL: nil)
          check(false, "unexpected sibling move")
        } catch {
          let failure = error as NSError
          check(
            failure.domain == NSCocoaErrorDomain && failure.code == NSFileWriteNoPermissionError,
            "A02 prior grant denied after relaunch (Cocoa error 513)")
        }
        report("PASS")
        exit(0)
      }
      if !second {
        let nested = root.appendingPathComponent("Documents/Trip")
        try fm.createDirectory(at: nested, withIntermediateDirectories: true)
        let sample = nested.appendingPathComponent("Photo.jpg")
        try expected.write(to: sample, options: .withoutOverwriting)
        let key = try fm.attributesOfItem(atPath: sample.path)[.systemFileNumber] as! NSNumber
        var destination: NSURL?
        try fm.trashItem(at: sample, resultingItemURL: &destination)
        guard let moved = destination as URL? else { exit(1) }
        try fm.moveItem(at: moved, to: sample)
        let restored = try fm.attributesOfItem(atPath: sample.path)
        check(
          restored[.systemFileNumber] as? NSNumber == key
            && fm.contents(atPath: sample.path) == expected,
          "Nested grant restored original identity and content")
      }
      var location: NSURL?
      guard let reference = (item as NSURL).fileReferenceURL() else { exit(1) }
      try fm.trashItem(at: reference, resultingItemURL: &location)
      check(!fm.fileExists(atPath: item.path), "moved to Trash")
      guard let trashed = location as URL? else {
        report("FAIL missing recovery URL")
        exit(1)
      }
      let occupant = Data(UUID().uuidString.utf8)
      try occupant.write(to: item, options: .withoutOverwriting)
      do {
        try fm.moveItem(at: trashed, to: item)
        report("FAIL replaced occupant")
        exit(1)
      } catch {
        check(fm.contents(atPath: item.path) == occupant, "occupied path preserved")
      }
      try fm.moveItem(at: item, to: root.appendingPathComponent(UUID().uuidString))
      try fm.moveItem(at: trashed, to: item)
      check(fm.contents(atPath: item.path) == expected, "restored bytes")
      report("PASS")
      exit(0)
    } catch {
      report("FAIL " + String(describing: error))
    }
    exit(1)
  }
}
let app = NSApplication.shared
let probe = Probe()
app.delegate = probe
DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
  report("FAIL timeout")
  exit(1)
}
app.run()
