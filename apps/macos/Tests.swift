import SwiftUI

@main struct Tests {
  @MainActor static func wait(_ store: Store) async throws {
    for _ in 0..<500 {
      if store.worker == nil { return }
      try await Task.sleep(nanoseconds: 10_000_000)
    }
    fatalError("Scan timed out")
  }
  @MainActor static func capture(
    _ store: Store, _ name: String, width: CGFloat = 940, height: CGFloat = 640
  ) throws {
    let view = NSHostingView(
      rootView: Content(store: store).frame(width: width, height: height).background(
        Color(nsColor: .windowBackgroundColor)))
    view.frame = NSRect(x: 0, y: 0, width: width, height: height)
    view.layoutSubtreeIfNeeded()
    let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
    view.cacheDisplay(in: view.bounds, to: rep)
    try rep.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: "target/mac/" + name + ".png"))
  }
  @MainActor static func main() async throws {
    _ = NSApplication.shared
    let fm = FileManager.default
    let root = URL(fileURLWithPath: "/private/tmp").appendingPathComponent(
      UUID().uuidString)
    let a = root.appendingPathComponent("Empty")
    let b = root.appendingPathComponent("Samples")
    for url in [a, b] { try fm.createDirectory(at: url, withIntermediateDirectories: true) }
    defer { try? fm.removeItem(at: root) }
    let key = "org.diskard.tests." + UUID().uuidString
    let defaults = UserDefaults(suiteName: key)!
    defer { defaults.removePersistentDomain(forName: key) }
    let store = Store(defaults: defaults)
    precondition(!store.started && store.locations.isEmpty)
    try capture(store, "Welcome")
    precondition(store.volumeSummary != nil)
    precondition(!store.accept([a], replacing: nil, startup: true))
    precondition(store.locations.isEmpty && store.worker == nil)
    precondition(!store.accept([URL(fileURLWithPath: "/")], replacing: nil, startup: false))
    let scope = Store(defaults: nil)
    scope.locations = [
      Location(url: a, scoped: false), Location(url: URL(fileURLWithPath: "/"), scoped: false),
    ]
    precondition(scope.hasStartup && scope.scanPaths == ["/", a.path])
    scope.remove("/")
    precondition(!scope.hasStartup && scope.scanPaths == [a.path])
    defaults.set([a.path: Data([1, 2])], forKey: "folders")
    let expired = Store(defaults: defaults)
    precondition(expired.expired == [a.path])
    expired.add([b])
    expired.scan()
    try await wait(expired)
    precondition(
      expired.snapshot?.report.complete == false && expired.snapshot?.report.skipped == 1)
    expired.add([a])
    expired.scan()
    try await wait(expired)
    precondition(expired.expired.isEmpty && expired.snapshot?.report.complete == true)
    expired.remove(a.path)
    expired.remove(b.path)
    store.add([a, b])
    store.remove(b.path)
    store.scan()
    try await wait(store)
    precondition(store.snapshot?.report.files == 0 && store.snapshot?.report.capacity != nil)
    try capture(store, "Empty")
    print("B01 B02 B05 empty scope, expired grant and volume passed")
    for (name, count) in [
      ("archive.zip", 100000), ("notes.pdf", 45000), ("main.swift", 12000), ("image.jpg", 25000),
    ] {
      try Data(repeating: 0, count: count).write(to: b.appendingPathComponent(name))
    }
    store.add([b])
    store.remove(a.path)
    store.scan()
    try capture(store, "Progress")
    store.stop()
    try await wait(store)
    precondition(store.snapshot == nil && store.message.contains("stopped"))
    store.scan()
    try await wait(store)
    let first = store.snapshot!
    precondition(first.report.bytes == 182000 && first.paths == [b.path])
    precondition(
      first.report.category(at: 0) == "Archives & installers"
        && first.report.category(at: 110000) == "Documents")
    precondition(first.report.ringCategory(CGPoint(x: 155, y: 85)) == "Archives & installers")
    precondition(first.report.ringCategory(CGPoint(x: 15, y: 85)) == "Documents")
    precondition(first.report.ringCategory(CGPoint(x: 85, y: 85)) == nil)
    try capture(store, "Overview")
    print("B03 B06 cancellation, retry and chart selection passed")
    try Data([1]).write(to: b.appendingPathComponent("new.txt"))
    store.scan()
    try await wait(store)
    let refreshed = store.snapshot!
    precondition(refreshed.date > first.date && refreshed.report.bytes == 182001)
    try fm.moveItem(at: b, to: root.appendingPathComponent("Moved"))
    store.scan()
    try await wait(store)
    precondition(
      store.stale && store.snapshot?.date == refreshed.date
        && store.message.contains("Refresh failed"))
    try capture(store, "Stale", width: 760, height: 520)
    store.add([a])
    store.scan()
    try await wait(store)
    precondition(store.snapshot?.report.skipped == 1 && store.snapshot?.report.complete == false)
    try capture(store, "Partial", width: 760, height: 520)
    try fm.moveItem(at: root.appendingPathComponent("Moved"), to: b)
    store.scan()
    try await wait(store)
    precondition(
      !store.stale && store.snapshot?.report.complete == true && store.snapshot?.report.files == 5)
    print("B04 B07 skipped scope, recovery, refresh and stale timestamp passed")
  }
}
