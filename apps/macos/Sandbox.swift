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
    if root.lastPathComponent == "after-erasure" {
      let reopened = Store()
      precondition(
        reopened.history.enabled && reopened.history.failure == nil
          && reopened.history.points.isEmpty)
      precondition(!FileManager.default.fileExists(atPath: reopened.history.file!.path))
      precondition(reopened.restored && reopened.snapshot?.report.files == 2050)
      precondition(reopened.plan.excluded == ["fixture"])
      reopened.plan.restoreSuggestions()
      reopened.history.enabled = false
      reopened.appearance = .system
      for location in reopened.locations { reopened.remove(location.id) }
      precondition(UserDefaults.standard.data(forKey: "summary.v1") == nil)
      reopened.remember = false
      reopened.autoRefresh = false
      UserDefaults.standard.synchronize()
      print("Erasure persisted across restart with summary and exclusions intact")
      print("PASS")
      exit(0)
    }
    let parent = root.deletingLastPathComponent()
    let first = root.lastPathComponent == "granted"
    let sibling = parent.appendingPathComponent(first ? "denied" : "granted")
    if first {
      UserDefaults.standard.removeObject(forKey: "folders")
      UserDefaults.standard.set(["fixture"], forKey: "hidden.v1")
      let mixed = Worker().scan([root.path, sibling.path])
      guard mixed?.files == 1025, mixed?.skipped == 1, mixed?.complete == false else {
        print("Unexpected sandbox coverage", mixed as Any)
        exit(1)
      }
      guard let home = Planning.home, home.hasPrefix("/Users/"),
        !home.contains("/Library/Containers/")
      else { exit(1) }
      print("Resolved account home independently of container")
      print("Denied sibling excluded")
    }
    if !first {
      // The real bookmark exists, but launching a demo must not redeem it.
      let session = Session(arguments: ["--demo"])
      let demo = session.store!
      demo.launch()
      precondition(
        demo.isDemo && demo.locations.isEmpty && demo.expired.isEmpty && demo.snapshot == nil
          && demo.worker == nil)
      precondition(
        !FileManager.default.isReadableFile(atPath: sibling.appendingPathComponent("load/0").path))
      demo.resetDemo()
      print("Demo ignored the live bookmark and automatic refresh before live launch")
    }
    let store = Store()
    if first {
      store.history.erase()
      store.history.enabled = true
      store.appearance = .dark
      store.remember = true
      store.autoRefresh = true
    } else {
      precondition(store.history.enabled && store.appearance == .dark)
      precondition(
        store.history.points.count == 1 && store.history.points.first?.scope == store.historyScope)
      store.launch()
      precondition(store.restored && !store.stale && store.worker == nil)
      precondition(
        store.snapshot?.report.files == 1025 && store.snapshot?.report.breakdown.isEmpty == true)
      print("Saved totals restored without paths or redundant scan")
    }
    store.add([root])
    precondition(store.snapshot == nil)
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
      if !first {
        precondition(
          store.history.points.count == 2 && store.history.points.first?.scope != store.historyScope
        )
        store.history.erase()
        precondition(UserDefaults.standard.data(forKey: "summary.v1") != nil)
        precondition(
          store.history.failure == nil
            && ScanHistory(file: store.history.file, enabled: true).points.isEmpty)
        print("History persisted through sandbox restart, split by grant and erased")
        let savedFile = sibling.appendingPathComponent("load/0")
        precondition(FileManager.default.isReadableFile(atPath: savedFile.path))
        precondition(open(savedFile.path, O_WRONLY) == -1 && (errno == EPERM || errno == EACCES))
        print("Saved read grant denied write access")
      }
      UserDefaults.standard.synchronize()
      print("PASS")
      exit(0)
    }
  }
}
