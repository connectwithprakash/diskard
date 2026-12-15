import AppKit

@main @MainActor final class TrashChecks: NSObject, NSApplicationDelegate {
  static func main() {
    let delegate = TrashChecks()
    NSApplication.shared.delegate = delegate
    DispatchQueue.main.asyncAfter(deadline: .now() + 45) { exit(1) }
    withExtendedLifetime(delegate) { NSApplication.shared.run() }
  }

  func application(_ application: NSApplication, open urls: [URL]) {
    guard urls.count == 1, let home = urls.first, home.lastPathComponent == "Fixture",
      home.deletingLastPathComponent().lastPathComponent.hasPrefix("diskard-trash."),
      home.deletingLastPathComponent().deletingLastPathComponent().path == "/private/tmp"
    else { exit(1) }
    Task {
      do {
        try await verify(home)
        print("PASS")
        exit(0)
      } catch {
        print("FAIL", error)
        exit(1)
      }
    }
  }

  func verify(_ home: URL) async throws {
    let fm = FileManager.default
    let store = Store(defaults: nil, home: home.path)
    store.add([home])
    store.scan()
    func settle() async throws {
      while store.worker != nil || store.cleanup.running {
        try await Task.sleep(nanoseconds: 10_000_000)
      }
    }
    try await settle()
    func row(_ name: String) -> ItemRow {
      var query = ItemQuery(category: "Documents")
      query.search = name
      return store.index!.page(query)!.rows.first { $0.name == name }!
    }
    let first = row("approved.txt")
    let second = row("changed.txt")
    let expected = try Data(contentsOf: first.url)
    precondition(UUID(uuidString: String(decoding: expected, as: UTF8.self)) != nil)
    store.chooseItem(first, true)
    store.chooseItem(second, true)
    store.reviewPlan()
    store.plan.validate()
    store.confirmMove()
    store.confirmMove()
    precondition(store.cleanup.running)
    try fm.moveItem(
      at: second.url,
      to: second.url.deletingLastPathComponent().appendingPathComponent("original.txt"))
    try fm.createSymbolicLink(
      at: second.url,
      withDestinationURL: first.url.deletingLastPathComponent().appendingPathComponent(
        "untouched.txt"))
    try await settle()
    precondition(store.cleanup.records.count == 2 && store.cleanup.records[1].result == .skipped)
    guard case .moved(let url?) = store.cleanup.records[0].result else {
      print("FAIL", store.cleanup.records[0].result)
      exit(1)
    }
    precondition(!fm.fileExists(atPath: first.path) && store.plan.items.isEmpty)
    precondition(store.cleanup.bytes == first.bytes && store.cleanup.measured != nil)
    var query = ItemQuery(category: "Documents")
    query.search = first.name
    precondition(store.index!.page(query)!.rows.isEmpty)
    try fm.moveItem(at: url, to: first.url)
    store.scan()
    try await settle()
    precondition(row(first.name).bytes == first.bytes)
    let restored = try Data(contentsOf: first.url)
    precondition(expected == restored)
    print("Reviewed move, duplicate confirmation, substituted link, refresh and recovery passed")
  }
}
