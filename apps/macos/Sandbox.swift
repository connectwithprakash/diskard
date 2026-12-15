import AppKit

@main @MainActor final class Sandbox: NSObject, NSApplicationDelegate {
  static func main() {
    let delegate = Sandbox()
    NSApplication.shared.delegate = delegate
    DispatchQueue.main.asyncAfter(deadline: .now() + 25) { exit(1) }
    withExtendedLifetime(delegate) { NSApplication.shared.run() }
  }

  func application(_ application: NSApplication, open urls: [URL]) {
    guard let root = urls.first else { exit(1) }
    let parent = root.deletingLastPathComponent()
    let first = root.lastPathComponent == "granted"
    let sibling = parent.appendingPathComponent(first ? "denied" : "granted")
    if first {
      UserDefaults.standard.removeObject(forKey: "folders")
      let mixed = Worker().scan([root.path, sibling.path])
      guard mixed?.files == 1025, mixed?.skipped == 1, mixed?.complete == false else {
        print("Unexpected sandbox coverage", mixed as Any)
        exit(1)
      }
      print("Denied sibling excluded")
    }
    let store = Store()
    store.add([root])
    print(
      "Locations", store.locations.count, store.message, "temporary", store.temporary(root.path))
    store.scan()
    Task {
      while store.worker != nil { try? await Task.sleep(nanoseconds: 10_000_000) }
      let count = first ? 1 : 2
      guard store.locations.count == count, store.snapshot?.report.complete == true,
        store.snapshot?.report.files == UInt64(1025 * count)
      else {
        print("Unexpected restored coverage", store.snapshot as Any)
        exit(1)
      }
      if !first { for location in store.locations { store.remove(location.id) } }
      UserDefaults.standard.synchronize()
      print("PASS")
      exit(0)
    }
  }
}
