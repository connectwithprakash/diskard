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
    let left = home.appendingPathComponent("Documents/Trip/twin.txt")
    let right = home.appendingPathComponent("Desktop/Trip/twin.txt")
    for file in [left, right] {
      try fm.createDirectory(
        at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      try Data(file.path.utf8).write(to: file)
    }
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
    let twins = ItemQuery(category: "Documents", search: "twin.txt")
    let pair = store.index!.page(twins)!.rows.filter { !$0.folder }
    precondition(pair.count == 2 && pair.allSatisfy { store.candidate($0) != nil })
    let chosen = pair.first { $0.path == left.path }!
    store.chooseItem(chosen, true)
    store.locations[0].fresh = false
    precondition(store.requiredFolders.map(\.path) == [left.deletingLastPathComponent().path])
    store.locations[0].fresh = true
    store.reviewPlan()
    store.plan.validate()
    store.confirmMove()
    try await settle()
    guard case .moved(let destination?) = store.cleanup.records.first?.result else { exit(1) }
    let untouched = try Data(contentsOf: right)
    precondition(untouched == Data(right.path.utf8) && !fm.fileExists(atPath: left.path))
    try fm.moveItem(at: destination, to: left)
    store.scan()
    try await settle()
    let recovered = try Data(contentsOf: left)
    precondition(
      recovered == Data(left.path.utf8)
        && store.index!.page(twins)!.rows.contains { $0.key == chosen.key })
    print("Nested selective move, twin preservation and restored identity passed")
    try untouched.write(to: left)
    store.scan()
    try await settle()
    let found = try Discovery.find(
      store.index!, categories: ["Documents"], home: home.path, demo: false, duplicates: true)
    guard let duplicate = found.first(where: { $0.file.path == left.path }),
      let keeper = duplicate.keep, keeper.path == right.path
    else { exit(1) }
    store.plan.add(PlannedItem(row: duplicate.file, cache: false, keep: keeper))
    store.reviewPlan()
    store.plan.validate()
    store.confirmMove()
    try await settle()
    guard case .moved(let trash?) = store.cleanup.records.first?.result else { exit(1) }
    let retained = try Data(contentsOf: right)
    precondition(retained == untouched)
    try fm.moveItem(at: trash, to: left)
    let restoredCopy = try Data(contentsOf: left)
    precondition(restoredCopy == untouched)
    store.scan()
    try await settle()
    print("EX01 verified duplicate Trash, preserved keeper and recovery")
    let first = row("approved.txt")
    let second = row("changed.txt")
    let expected = try Data(contentsOf: first.url)
    precondition(UUID(uuidString: String(decoding: expected, as: UTF8.self)) != nil)
    store.chooseItem(first, true)
    store.chooseItem(second, true)
    store.reviewPlan()
    store.plan.reviewing = false
    store.confirmMove()
    let unchanged = try Data(contentsOf: first.url)
    precondition(!store.cleanup.running && store.plan.items.count == 2 && unchanged == expected)
    print("Cancelled review preserved both selections and original fixture")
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
    guard let cache = store.suggestions.first else { exit(1) }
    store.chooseItem(cache, true)
    store.chooseItem(row(first.name), true)
    store.reviewPlan()
    store.plan.validate()
    store.runReviewed { item, home, paths in
      let result = MoveRecord.execute(item, home: home, paths: paths)
      store.cleanup.stopping = true
      return result
    }
    try await settle()
    guard case .moved(let cacheURL?) = store.cleanup.records.first?.result,
      store.cleanup.records.last?.result == .pending
    else { exit(1) }
    try fm.moveItem(at: cacheURL, to: cache.url)
    store.scan()
    try await settle()
    store.retryFailures()
    precondition(store.plan.items.map(\.id) == [first.key] && !store.plan.checked)
    store.plan.validate()
    store.confirmMove()
    let downloads = home.appendingPathComponent("Downloads")
    let relocated = home.appendingPathComponent("Relocated")
    try fm.moveItem(at: downloads, to: relocated)
    try await settle()
    precondition(store.cleanup.records.map(\.result) == [.skipped])
    try fm.moveItem(at: relocated, to: downloads)
    store.scan()
    try await settle()
    func artifact(_ suffix: String) -> ItemRow {
      var q = ItemQuery(category: "Developer")
      q.search = suffix
      if suffix == ".xcactivitylog" {
        q.before = 1_000_000_001
        q.group = store.snapshot!.report.artifacts!.first { $0.kind == "buildLogs" }!.path
      }
      return store.index!.page(q)!.rows.first { !$0.folder && $0.name.hasSuffix(suffix) }!
    }
    let object = artifact("main.o")
    let log = artifact(".xcactivitylog")
    precondition(store.candidate(artifact("Edited.swift")) == nil)
    let project = XcodeEvidence.project(object, home: home.path)!
    let info = project.appendingPathComponent("info.plist")
    let old = try Data(contentsOf: info)
    let date = Date(timeIntervalSince1970: 1_000_000_000)
    var recent =
      try PropertyListSerialization.propertyList(from: old, format: nil) as! [String: Any]
    recent["LastAccessedDate"] = Date()
    let changed = try PropertyListSerialization.data(
      fromPropertyList: recent, format: .xml, options: 0)
    store.chooseItem(object, true)
    store.chooseItem(log, true)
    store.reviewPlan()
    store.plan.validate()
    guard store.plan.items.count == 2 && store.plan.checked else {
      for row in [object, log] {
        print(
          "Fixture", row.url.pathExtension, "access", row.access(), "evidence",
          XcodeEvidence.verified(row, home: home.path), "candidate", store.candidate(row) != nil)
        for url in [
          row.url, info, project.appendingPathComponent("Logs/Build/LogStoreManifest.plist"),
          object.url.deletingLastPathComponent().appendingPathComponent("Twin.LinkFileList"),
        ] {
          print(
            "Record", url.lastPathComponent, "old and readable",
            XcodeEvidence.oldFile(url, limit: 2_097_152) != nil)
        }
      }
      print("FAIL Xcode preflight")
      exit(1)
    }
    store.confirmMove()
    try changed.write(to: info)
    try fm.setAttributes([.modificationDate: date], ofItemAtPath: info.path)
    try await settle()
    precondition(store.cleanup.records.map(\.result) == [.skipped, .skipped])
    try old.write(to: info)
    try fm.setAttributes([.modificationDate: date], ofItemAtPath: info.path)
    store.scan()
    try await settle()
    print("Recent workspace activity after confirmation locked both old artifacts")
    for item in [object, log] {
      guard store.candidate(item) != nil else {
        print("FAIL Xcode evidence", item.url.pathExtension)
        exit(1)
      }
      store.chooseItem(item, true)
    }
    store.reviewPlan()
    store.plan.validate()
    store.confirmMove()
    store.confirmMove()
    try await settle()
    precondition(store.cleanup.records.count == 2 && store.cleanup.moved.count == 2)
    for record in store.cleanup.records {
      guard case .moved(let destination?) = record.result else { exit(1) }
      try fm.moveItem(at: destination, to: record.item.row.url)
    }
    store.scan()
    try await settle()
    precondition(artifact("main.o").key == object.key && artifact(".xcactivitylog").key == log.key)
    print("F03 F06 verified Xcode object and build log recovered with unchanged identities")
    print("Cache recovery, Stop, retry scope and parent rename passed")
    print("Reviewed move, duplicate confirmation, substituted link, refresh and recovery passed")
  }
}
