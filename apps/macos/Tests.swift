import SwiftUI

private final class FixtureDelegate: NSObject, NSApplicationDelegate {
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

// The hosted desktop can be shorter than the standard content plus title bar.
// Exercise the requested viewport independently of the runner's usable screen.
private final class MatrixWindow: NSWindow {
  override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
    frameRect
  }
}

@main struct Tests {
  @MainActor static func launchContrast() throws {
    enum Failure: Error {
      case missingColors(String)
      case insufficientContrast(String, Double)
    }
    // Sample the actual label and fill, not just the design token values.
    func luminance(_ rgb: Int) -> Double {
      func channel(_ shift: Int) -> Double {
        let v = Double((rgb >> shift) & 255) / 255
        return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
      }
      return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
    }
    for name in ["Try Demo", "Scan sample Mac", "Scan my Mac…"] {
      for dark in [false, true] {
        for scale in [1.0, 2.0] {
          let renderer = ImageRenderer(
            content: LaunchAction(title: name) {}
              .environment(\.colorScheme, dark ? .dark : .light))
          renderer.scale = scale
          let image = renderer.cgImage!
          let w = image.width
          let h = image.height
          let ctx = CGContext(
            data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
          ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
          let bytes = ctx.data!.assumingMemoryBound(to: UInt8.self)
          var hist = [Int: Int]()
          for y in h / 4..<3 * h / 4 {
            for x in w / 6..<5 * w / 6 {
              let i = (y * w + x) * 4
              if bytes[i + 3] != 255 { continue }
              let rgb = Int(bytes[i]) << 16 | Int(bytes[i + 1]) << 8 | Int(bytes[i + 2])
              hist[rgb, default: 0] += 1
            }
          }
          let colors = hist.sorted { $0.value > $1.value }
          guard colors.count >= 2, colors[1].value >= 8 else {
            throw Failure.missingColors(name)
          }
          let a = luminance(colors[0].key)
          let b = luminance(colors[1].key)
          let ratio = (max(a, b) + 0.05) / (min(a, b) + 0.05)
          print("RC05", name, scale, dark ? "dark" : "light", ratio)
          guard ratio >= 4.5 else { throw Failure.insufficientContrast(name, ratio) }
        }
      }
    }
  }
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
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: width, height: height),
      styleMask: [.titled, .resizable], backing: .buffered, defer: false)
    window.appearance = NSAppearance(named: name.hasSuffix("Dark") ? .darkAqua : .aqua)
    window.contentView = view
    defer { window.contentView = nil }
    view.frame = NSRect(x: 0, y: 0, width: width, height: height)
    view.layoutSubtreeIfNeeded()
    let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
    view.cacheDisplay(in: view.bounds, to: rep)
    try rep.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: "target/mac/" + name + ".png"))
  }
  // Use the same files in both modes. Disable only candidate discovery, not
  // the explorer, directory traversal or callback into Swift.
  @MainActor static func compareSuggestions(_ root: URL) throws {
    let home = root.appendingPathComponent("BenchmarkHome")
    let cache = home.appendingPathComponent(".npm/_cacache/content-v2/sha512/aa/bb")
    try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
    let count = 2048
    for i in 1...count {
      let url = cache.appendingPathComponent(String(format: "%0124x", i))
      try Data(repeating: 42, count: i).write(to: url)
      var times = [
        timeval(tv_sec: 1_000_000_000, tv_usec: 0), timeval(tv_sec: 1_000_000_000, tv_usec: 0),
      ]
      precondition(utimes(url.path, &times) == 0)
    }
    let paths = [home.path]
    precondition(Worker().scan(paths, home: home.path)?.suggestions?.count == 100)
    for enabled in [false, true, true, false] {
      let worker = Worker()
      let start = ProcessInfo.processInfo.systemUptime
      let report = worker.scan(paths, home: enabled ? home.path : nil)!
      let elapsed = ProcessInfo.processInfo.systemUptime - start
      precondition(report.files == UInt64(count) && report.bytes == UInt64(count * (count + 1) / 2))
      let expected: [UInt64] = enabled ? (1949...2048).reversed().map { UInt64($0) } : []
      precondition(report.suggestions?.map(\.bytes) == expected)
      print("CACHE enabled=\(enabled) files=\(count) elapsed_ms=\(Int(elapsed*1000))")
    }
    for i in 1...count {
      let bytes = try Data(contentsOf: cache.appendingPathComponent(String(format: "%0124x", i)))
      precondition(bytes == Data(repeating: 42, count: i))
    }
  }
  @MainActor static func developerGuides(_ store: Store) throws {
    let hostile = "/tmp/$(touch invalid)/\"test; echo x"
    let routes = ["xcode", "buildLogs", "deviceSupport", "simulator", "docker", "ollama",
      "hermesInstall", "hermesCache", "pip", "uv", "rustDebug", "npm"]
    func fixture(_ kind: String, _ path: String) -> ArtifactGroup {
      ArtifactGroup(kind: kind, path: path, categories: ["Developer": 100], bytes: 100, files: 1, latest: nil)
    }
    let allowed = ["ollama list", "python3 -m pip cache dir", "uv cache dir", "hermes status",
      "cargo clean --profile dev --dry-run --verbose", "npm config get cache"]
    for kind in routes {
      let group = fixture(kind, hostile)
      let guide = group.cleanupGuide!
      precondition(guide.owner != nil || allowed.contains(guide.inspection ?? ""))
      precondition(!guide.check.isEmpty && !guide.consequence.isEmpty && !guide.action.isEmpty)
    }
    for kind in ["unknown", "system", "backup", "managedCache"] {
      precondition(fixture(kind, hostile).cleanupGuide == nil)
    }
    let shared = fixture("simulator", "/System/Volumes/Data/Library/Developer/CoreSimulator")
    precondition(shared.cleanupGuide!.action.contains("shared"))
    let runtime = fixture("simulator", "/System/Library/AssetsV2/com_apple_MobileAsset_iOSSimulatorRuntime")
    precondition(runtime.cleanupGuide!.action.contains("runtime"))
    let group = store.snapshot!.report.artifacts!.first { $0.kind == "rustDebug" }!
    for dark in [false, true] {
      let view = NSHostingView(rootView: DeveloperGuideSheet(
        store: store, group: group, guide: group.cleanupGuide!, reviewing: dark
      ).background(Color(nsColor: .windowBackgroundColor)).environment(\.colorScheme, dark ? .dark : .light))
      view.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
      view.frame = NSRect(origin: .zero, size: view.fittingSize)
      view.layoutSubtreeIfNeeded()
      precondition(view.bounds.width <= 480 && view.bounds.height <= 410)
      let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
      view.cacheDisplay(in: view.bounds, to: bitmap)
      let name = dark ? "GuideDark" : "GuideLight"
      try bitmap.representation(using: .png, properties: [:])!.write(
        to: URL(fileURLWithPath: "target/mac/" + name + ".png"))
    }
    precondition(store.plan.items.isEmpty)
    print("F04 owner guidance, inspection allowlist and bounded sheet passed")
  }

  @MainActor static func storageCoverage(_ root: URL) async throws {
    let home = root.appendingPathComponent("Coverage")
    let cache = ".npm/_cacache/content-v2/sha512/aa/bb/"
    func write(_ path: String, _ bytes: Int) throws {
      let file = home.appendingPathComponent(path)
      try FileManager.default.createDirectory(
        at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      try Data(repeating: 42, count: bytes).write(to: file)
      var times = Array(repeating: timeval(tv_sec: 1_000_000_000, tv_usec: 0), count: 2)
      precondition(utimes(file.path, &times) == 0)
    }
    for i in 1...14 { try write(cache + String(format: "%0124x", i), i) }
    try write("Work/a/blob", 123)
    try write("Work/b/blob", 456)
    try write("Work-old/a/blob", 111)
    try write(".ollama/models/blobs/sha256-abc", 321)
    try write("Developer/project/target/debug/deps/object", 111)
    try write(".hermes/installs/version/file", 11)
    let store = Store(defaults: nil, home: home.path)
    store.add([home])
    store.scan()
    try await wait(store)
    let report = store.snapshot!.report
    precondition(
      report.categories["AI models"]?.bytes == 321 && report.categories["Developer"]?.bytes == 122)
    for category in ["AI models", "Developer"] {
      var q = ItemQuery(category: category)
      q.flat = true
      let files = store.index!.page(q)!.rows
      precondition(!files.isEmpty && files.allSatisfy { store.candidate($0) == nil })
    }
    try developerGuides(store)
    let locations = report.breakdown["Other"]!
    precondition(locations.map { $0.size.bytes } == [579, 111])
    var query = ItemQuery(category: "Other")
    query.flat = true
    query.location = locations[0].path
    let page = store.index!.page(query)!
    precondition(page.bytes == 579 && page.files == 2)
    query.resetFilters()
    precondition(store.index!.page(query)!.bytes == 690)
    store.selected = "Other"
    let model = store.session(for: "Other")
    model.query = query
    func loadLocation(_ expected: UInt64) async throws {
      model.load(store.index!)
      for _ in 0..<100 where model.busy { try await Task.sleep(nanoseconds: 10_000_000) }
      precondition(!model.busy && model.result?.bytes == expected)
    }
    try await loadLocation(690)
    try capture(store, "OtherCompactDark", width: 760, height: 520)
    model.query.location = locations[0].path
    try await loadLocation(579)
    try capture(store, "OtherStandard")
    let first = store.suggestions[0]
    store.plan.hide(first, true)
    store.stageCacheBatch()
    precondition(
      store.plan.items.map { $0.row.bytes } == Array((4...13).reversed())
        && !store.plan.contains(first))
    store.reviewPlan()
    precondition(store.plan.reviewing && !store.plan.checked)
    store.plan.remove(store.plan.items[0].id)
    precondition(store.plan.items.count == 9 && !store.plan.checked)
    store.plan.clear()
    precondition(Worker().scan([home.path], home: home.path)!.files == report.files)
    try Data([1]).write(to: store.suggestions[1].url)
    store.stageCacheBatch()
    precondition(store.plan.items.count == 9 && !store.plan.contains(store.suggestions[1]))
    precondition(store.message.contains("unavailable"))
    print("Storage coverage, Other location isolation and reversible cache batch passed")
  }

  @MainActor static func planning(_ root: URL) async throws {
    let fm = FileManager.default
    let suite = "org.diskard.plan." + UUID().uuidString
    let prefs = UserDefaults(suiteName: suite)!
    defer { prefs.removePersistentDomain(forName: suite) }
    let home = root.appendingPathComponent("TestHome")
    let cache = home.appendingPathComponent(
      ".npm/_cacache/content-v2/sha512/aa/bb/" + String(repeating: "c", count: 124))
    let download = home.appendingPathComponent("Downloads/Example.dmg")
    let locked = home.appendingPathComponent("Caches/Unknown.dmg")
    func make(_ url: URL, _ bytes: UInt64) throws {
      try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
      try Data().write(to: url, options: .atomic)
      let handle = try FileHandle(forWritingTo: url)
      try handle.truncate(atOffset: bytes)
      try handle.close()
      var times = [
        timeval(tv_sec: 1_000_000_000, tv_usec: 0), timeval(tv_sec: 1_000_000_000, tv_usec: 0),
      ]
      precondition(utimes(url.path, &times) == 0)
    }
    try make(cache, 2_000_000_000)
    try make(download, 2_100_000_000)
    try make(locked, 1024)
    let store = Store(defaults: prefs, home: home.path)
    store.add([home])
    store.scan()
    try await wait(store)
    func find(_ path: URL, _ category: String) -> ItemRow {
      var query = ItemQuery(category: category)
      query.search = path.lastPathComponent
      return store.index!.page(query)!.rows.first { $0.path == path.path }!
    }
    precondition(store.suggestions.count == 1 && store.plan.items.isEmpty)
    let offer = store.suggestions[0]
    let card = NSHostingView(
      rootView: SuggestionList(store: store, excluded: false, expanded: .constant(false))
        .padding(18).frame(width: 480).background(Color(nsColor: .windowBackgroundColor))
        .environment(\.colorScheme, .dark))
    card.appearance = NSAppearance(named: .darkAqua)
    card.frame = NSRect(origin: .zero, size: card.fittingSize)
    card.layoutSubtreeIfNeeded()
    precondition(card.bounds.width <= 480 && card.bounds.height > 120)
    let image = card.bitmapImageRepForCachingDisplay(in: card.bounds)!
    card.cacheDisplay(in: card.bounds, to: image)
    try image.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: "target/mac/Suggestions.png"))
    precondition(offer.path == cache.path && store.candidate(find(locked, "Caches")) == nil)
    store.plan.hide(offer, true)
    store.scan()
    try await wait(store)
    let blob = find(cache, "Caches")
    precondition(store.plan.hidden(blob) && store.candidate(blob) != nil)
    precondition(Planning(home: home.path, defaults: prefs).hidden(blob))
    store.plan.hide(blob, false)
    let dmg = find(download, "Archives & installers")
    let alias = home.appendingPathComponent("Downloads/Alias.dmg")
    try fm.linkItem(at: download, to: alias)
    precondition(store.candidate(dmg) == nil)
    try fm.removeItem(at: alias)
    store.chooseItem(dmg, true)
    store.chooseItem(blob, true)
    store.chooseItem(store.suggestions[0], true)
    precondition(store.plan.items.count == 2 && store.plan.bytes == 4_100_000_000)
    store.selected = "Archives & installers"
    let session = store.session(for: store.selected!)
    session.query.search = "Example"
    session.load(store.index!)
    while session.busy { try await Task.sleep(nanoseconds: 10_000_000) }
    session.inspect(dmg)
    try capture(store, "Plan", width: 940, height: 640)
    try capture(store, "SmallPlan", width: 760, height: 520)
    session.query.search = "not-present"
    session.load(store.index!)
    while session.busy { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(session.result?.files == 0 && store.plan.bytes == 4_100_000_000)
    store.reviewPlan()
    store.plan.validate()
    precondition(store.plan.checked && store.plan.reviewing)
    func render<V: View>(_ content: V, _ name: String) throws {
      let view = NSHostingView(rootView: content.background(Color(nsColor: .windowBackgroundColor)))
      view.frame = NSRect(origin: .zero, size: view.fittingSize)
      view.layoutSubtreeIfNeeded()
      let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
      view.cacheDisplay(in: view.bounds, to: rep)
      try rep.representation(using: .png, properties: [:])!.write(
        to: URL(fileURLWithPath: "target/mac/" + name + ".png"))
    }
    try render(PlanReview(store: store), "Review07")
    precondition(store.requiredFolders.isEmpty)
    store.locations[0].fresh = false
    precondition(store.requiredFolders.count == 2)
    store.locations[0].fresh = true
    var calls = 0
    store.runReviewed { _, _, _ in
      calls += 1
      store.cleanup.stopping = true
      return .moved(nil)
    }
    store.runReviewed { _, _, _ in fatalError("duplicate execution") }
    let interrupted = Store(defaults: prefs, home: home.path)
    interrupted.launch()
    precondition(
      interrupted.message.contains("interrupted") && interrupted.plan.items.isEmpty
        && interrupted.worker == nil)
    while store.cleanup.running { await Task.yield() }
    try await wait(store)
    precondition(calls == 1 && store.cleanup.records.map(\.result) == [.moved(nil), .pending])
    store.cleanup.available = nil
    store.finish(nil, paths: store.scanPaths)
    precondition(store.stale && store.cleanup.bytes == dmg.bytes && !store.canPlan)
    try render(Receipt(store: store), "Receipt07")
    store.scan()
    try await wait(store)
    store.retryFailures()
    precondition(store.plan.items.map(\.id) == [blob.key] && !store.plan.checked)
    store.plan.validate()
    store.runReviewed { _, _, _ in .failed }
    while store.cleanup.running { await Task.yield() }
    try await wait(store)
    precondition(store.cleanup.bytes == 0 && store.cleanup.retryable.count == 1)
    store.retryFailures()
    store.chooseItem(dmg, true)
    store.reviewPlan()
    store.plan.validate()
    print(
      "E01-E05 E07 simulated stop, retry, interruption, stale receipt and missing capacity passed")
    store.plan.remove(dmg.key)
    precondition(store.plan.bytes == 2_000_000_000 && !store.plan.checked)
    store.plan.reviewing = false
    precondition(
      store.plan.contains(blob) && Planning(home: home.path, defaults: prefs).items.isEmpty)
    store.reviewPlan()
    store.plan.remove(blob.key)
    precondition(!store.plan.reviewing && store.plan.items.isEmpty)
    for row in [dmg, blob] { precondition(row.access() == .local) }
    store.chooseItem(dmg, true)
    store.scan()
    store.stop()
    try await wait(store)
    store.reviewPlan()
    precondition(!store.canPlan && !store.plan.invalid.isEmpty && store.plan.bytes == 0)
    store.plan.clear()
    store.scan()
    try await wait(store)
    store.chooseItem(dmg, true)
    store.reviewPlan()
    try make(download, 2_100_000_000)
    store.plan.validate()
    precondition(store.plan.invalid.contains(dmg.key))
    store.plan.clear()
    store.plan.hide(blob, true)
    try make(cache, 2_000_000_000)
    store.scan()
    try await wait(store)
    precondition(store.suggestions.count == 1 && !store.plan.hidden(store.suggestions[0]))
    store.chooseItem(store.suggestions[0], true)
    store.remove(home.path)
    precondition(store.plan.items.isEmpty && store.suggestions.isEmpty)
    print(
      "D01-D07 suggestions, exclusions, 4.1 GB selection, review, stale and revoked scope passed")
  }
  @MainActor static func artifacts(_ root: URL) async throws {
    let home = root.appendingPathComponent("Artifacts")
    let fm = FileManager.default
    let base = "Library/Developer/Xcode/DerivedData/Twin-"
    let a = base + String(repeating: "a", count: 28)
    let b = base + String(repeating: "b", count: 28)
    let paths = [
      a + "/Build/Intermediates.noindex/main.o", a + "/SourcePackages/checkouts/Edited.swift",
      b + "/Build/Intermediates.noindex/main.o", a + "/Logs/Build/fake.xcactivitylog",
      "Library/Logs/Unknown/debug.log", "Library/Caches/com.apple.Safari/entry",
      "Library/Caches/Shared/file.txt", "Library/Caches/unassigned.bin",
      "Library/Application Support/MobileSync/Backup/Phone/data",
      "Library/Containers/com.docker.docker/Data/vms/0/Docker.raw",
      ".ollama/models/blobs/test.gguf", "Other/Library/Caches/app/fake",
    ]
    for (i, path) in paths.enumerated() {
      let url = home.appendingPathComponent(path)
      try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
      try Data(repeating: 5, count: (i + 1) * 1000).write(to: url)
    }
    let store = Store(defaults: nil, home: home.path)
    store.add([home])
    store.scan()
    try await wait(store)
    let report = store.snapshot!.report
    let groups = report.artifacts!
    precondition(report.bytes == 78000 && groups.reduce(0) { $0 + $1.bytes } == 66000)
    precondition(groups.filter { $0.kind == "xcode" }.count == 2)
    precondition(groups.first { $0.kind == "buildLogs" }?.bytes == 4000)
    precondition(
      groups.first { $0.name == "com.apple.Safari" }!.guidance.contains("suggests Safari"))
    precondition(groups.first { $0.name == "Shared" }!.guidance.contains("Unknown owner"))
    for group in groups {
      for (category, bytes) in group.categories {
        var q = store.session(for: category, group: group.id).query
        q.search = "Artifacts"
        let result = store.index!.page(q)!
        precondition(result.bytes == bytes && result.rows.first?.path == group.path)
        let leaves = result.rows.filter { !$0.folder }
        precondition(leaves.reduce(0) { $0 + $1.bytes } == bytes)
        for row in leaves {
          precondition(store.candidate(row) == nil)
          var direct = ItemQuery(category: category)
          direct.search = row.path
          let found = store.index!.page(direct)!.rows.first { $0.path == row.path }!
          precondition(store.candidate(found) == nil)
        }
      }
    }
    for page in ArtifactPage.allCases {
      store.selected = page.rawValue
      try capture(store, page == .system ? "System08" : "Developer08", width: 780, height: 560)
      let selection = store.investigation(page)
      selection.expanded = Set(groups.map(\.id))
      let panel = NSHostingView(
        rootView: ArtifactBrowser(store: store, page: page, index: store.index!).frame(
          width: 510, height: 430
        ).padding().background(Color(nsColor: .windowBackgroundColor)))
      panel.frame = NSRect(origin: .zero, size: panel.fittingSize)
      panel.layoutSubtreeIfNeeded()
      let bitmap = panel.bitmapImageRepForCachingDisplay(in: panel.bounds)!
      panel.cacheDisplay(in: panel.bounds, to: bitmap)
      try bitmap.representation(using: .png, properties: [:])!.write(
        to: URL(fileURLWithPath: "target/mac/" + page.rawValue + ".png"))
    }
    let previous = store.investigation(.system)
    store.remove(home.path)
    precondition(store.investigation(.system) !== previous && store.snapshot == nil)
    print(
      "F01-F07 group reconciliation, ownership hints, scoped pages, source, lookalikes and managed locks passed"
    )
  }
  @MainActor static func identityFixture(_ root: URL) async throws {
    let fm = FileManager.default
    let home = root.appendingPathComponent("Identity")
    func eligible(_ relative: String) -> Bool {
      Planning.personalPath(
        ItemRow(
          path: home.path + "/" + relative, depth: 0, folder: false,
          expanded: false, files: 1, bytes: 1, modified: nil, identity: nil), home: home.path)
    }
    for name in [
      "Documents/Trip/Plan.docx", "Desktop/notes.txt", "Pictures/Travel/IMG.JPG", "Movies/Clip.mp4",
      "Music/Album/Track.wav", "Downloads/Archive/File.zip",
    ] {
      precondition(eligible(name))
    }
    for name in [
      "Documents/../Library/x.txt", "Pictures/Library.photoslibrary/originals/x.jpg",
      "Documents/.cache/x.txt", "Music/Music/Media/x.mp3", "Desktop/Test.app/Contents/x.pdf",
      "Downloads/node_modules/pkg/readme.md", "Documents/code.swift", "Library/x.txt",
      "Documents/.hidden.txt",
    ] {
      precondition(!eligible(name))
    }
    let deep = home.appendingPathComponent("Downloads/One/Two/Three/Four/Five/Six/Seven/Eight")
    try fm.createDirectory(at: deep, withIntermediateDirectories: true)
    let prefix = String(repeating: "Quarterly-", count: 12)
    let names = [prefix + "Café-🌿-A.txt", prefix + "Cafe\u{301}-🌿-B.txt"]
    for name in names { try Data("hello".utf8).write(to: deep.appendingPathComponent(name)) }
    let source = home.appendingPathComponent("Keep.swift")
    try Data("retain".utf8).write(to: source)
    try fm.linkItem(at: source, to: deep.appendingPathComponent("KeepAlias.swift"))
    let store = Store(defaults: nil, home: home.path)
    store.add([home, deep])
    store.scan()
    try await wait(store)
    let report = store.snapshot!.report
    precondition(report.files == 3 && report.bytes == 16 && store.plan.items.isEmpty)
    let sourceRows = store.index!.page(ItemQuery(category: "Developer", search: "Keep"))!.rows
    let code = sourceRows.filter { !$0.folder }
    precondition(code.count == 1 && store.candidate(code[0]) == nil)
    let session = store.session(for: "Documents")
    session.query.search = "Quarterly"
    session.load(store.index!)
    while session.busy { try await Task.sleep(for: .milliseconds(10)) }
    let rows = session.result!.rows.filter { !$0.folder }
    precondition(rows.count == 2 && Set(rows.map(\.actionName)).count == 2)
    for row in rows {
      precondition(
        names.contains(row.name) && row.path.hasSuffix(row.name)
          && row.actionName.contains(row.name))
      precondition(store.candidate(row) != nil)
    }
    store.chooseItem(rows[0], true)
    store.locations.indices.forEach { store.locations[$0].fresh = false }
    precondition(store.requiredFolders.map(\.path) == [deep.path])
    store.chooseItem(rows[0], false)
    session.inspect(rows[0])
    store.selected = "Documents"
    try capture(store, "UnicodeCompact", width: 760, height: 520)
    print("Q10a Q11a nested roots, hard link and distinct equal-sized Unicode paths passed")
  }

  @MainActor static func history(_ root: URL) async throws {
    let home = root.appendingPathComponent("PrivateHome")
    let fm = FileManager.default
    try fm.createDirectory(at: home, withIntermediateDirectories: true)
    let doc = home.appendingPathComponent("Secret.pdf")
    let archive = home.appendingPathComponent("Install.zip")
    try Data(count: 100).write(to: doc)
    try Data(count: 300).write(to: archive)
    let suite = UUID().uuidString
    let prefs = UserDefaults(suiteName: suite)!
    defer { prefs.removePersistentDomain(forName: suite) }
    prefs.set(["fixture"], forKey: "hidden.v1")
    let file = root.appendingPathComponent("history.json")
    do {
      let one = root.appendingPathComponent("SingleByte")
      try fm.createDirectory(at: one, withIntermediateDirectories: true)
      try Data([1]).write(to: one.appendingPathComponent("One.txt"))
      let sample = Store(defaults: nil, home: one.path, historyFile: root.appendingPathComponent("one.json"))
      sample.add([one])
      sample.history.enabled = true
      sample.scan()
      try await wait(sample)
      guard let point = sample.history.points.first, point.total == 1,
        exactBytes(point.total) == "1 byte" else { throw CocoaError(.fileReadCorruptFile) }
      var calendar = Calendar(identifier: .gregorian)
      calendar.timeZone = TimeZone(secondsFromGMT: 0)!
      func groups(_ hours: [Int]) -> [Int] {
        let points = hours.map { hour in
          Observation(id: UUID(), date: Date(timeIntervalSince1970: Double(hour * 3600)),
            scope: point.scope, bytes: point.bytes)
        }
        return ScanInterval.segments(points, calendar: calendar).map(\.count)
      }
      precondition(groups([22, 23, 24, 25]) == [4])
      precondition(groups([0, 24, 48, 96, 120]) == [3, 2])
      precondition(groups([23, 48]) == [1, 1])
      print("RC23 one-byte scan, hourly, consecutive days and skipped calendar day passed")
    }
    let store = Store(defaults: prefs, home: home.path, historyFile: file)
    store.add([home])
    store.scan()
    try await wait(store)
    precondition(!store.history.enabled && !fm.fileExists(atPath: file.path))
    store.history.enabled = true
    store.remember = true
    store.scan()
    try await wait(store)
    let first = store.history.points.first!
    precondition(store.history.points.count == 1 && first.changes(from: first).isEmpty)
    let originalDate = store.snapshot!.date
    let previousCount = store.history.points.count
    store.scan()
    store.stop()
    try await wait(store)
    precondition(store.stale && store.snapshot?.date == originalDate && !store.canPlan)
    precondition(
      store.message.contains("Previous scan") && store.history.points.count == previousCount)
    let stoppedAt = store.visited
    try await Task.sleep(for: .milliseconds(100))
    precondition(store.worker == nil && store.visited == stoppedAt)
    try capture(store, "StoppedRefresh", width: 760, height: 520)
    print("Q04b cancelled refresh retained timestamp, blocked planning and recorded no history")
    try Data(count: 1_000_100).write(to: doc)
    try fm.removeItem(at: archive)
    store.scan(manual: false)
    try await wait(store)
    precondition(store.history.points.count == 1)
    store.selected = "History"
    store.scan()
    try await wait(store)
    precondition(store.history.points.count == 2 && store.selected == "History")
    let last = store.history.points.last!
    precondition(HistoryView.nearest(last.date, in: [first, last])?.id == last.id)
    precondition(HistoryView.axis(-1) == "−1 B" && HistoryView.axis(0) == "0 B")
    precondition(HistoryView.axis(0.5).isEmpty && HistoryView.axis(-0.5).isEmpty)
    precondition(HistoryView.axis(250000) != HistoryView.axis(500000))
    precondition(HistoryView.relativeAxis(low: 52_499_615_007, high: 52_500_615_007))
    precondition(!HistoryView.relativeAxis(low: 310_000_000_000, high: 335_000_000_000))
    let changes = last.changes(from: first)
    precondition(last.date > first.date && changes.first?.delta == 1_000_000)
    precondition(changes.first?.label == "+" + size(1_000_000))
    precondition(first.changes(from: last).isEmpty)
    precondition(
      changes.first?.id == "Documents" && changes.first!.delta > 0 && changes.last!.delta < 0)
    precondition(changes.last?.after == 0 && last.scope == store.liveScope)
    let data = try Data(contentsOf: file)
    let objects = try JSONSerialization.jsonObject(with: data) as! [[String: Any]]
    precondition(objects.allSatisfy { Set($0.keys) == ["id", "date", "scope", "bytes"] })
    let raw = String(decoding: data, as: UTF8.self)
    for text in ["Secret", "PrivateHome", "Install.zip", root.path] {
      precondition(!raw.contains(text))
    }
    for dark in [true, false] {
      let panel = NSHostingView(
        rootView: HistoryView(store: store).frame(width: 510, height: 450).padding().background(
          dark ? Color.black : Color.white
        ).environment(\.colorScheme, dark ? .dark : .light))
      panel.frame = NSRect(origin: .zero, size: panel.fittingSize)
      panel.layoutSubtreeIfNeeded()
      let bitmap = panel.bitmapImageRepForCachingDisplay(in: panel.bounds)!
      panel.cacheDisplay(in: panel.bounds, to: bitmap)
      try bitmap.representation(using: .png, properties: [:])!.write(
        to: URL(
          fileURLWithPath: dark ? "target/mac/HistoryDark09.png" : "target/mac/HistoryLight09.png"))
    }
    let report = store.snapshot!.report
    let scope = first.scope
    do {
      let original = store.history
      defer { store.history = original }
      let now = Date()
      var month = ScanHistory(file: root.appendingPathComponent("month.json"), enabled: true)
      for day in 1...30 where day != 15 && day != 16 {
        let mb = [
          "Developer": 38400 + (day >= 7 ? 5800 : 0) + (day >= 20 ? 7200 : 0),
          "Documents": 50200 + day * 65 + (day >= 13 ? 4600 : 0),
          "Photos & video": 89600 + (day >= 4 ? 3800 : 0) - (day >= 23 ? 2600 : 0),
          "Applications": 41600 + (day >= 17 ? 1700 : 0),
          "Caches": 18700 + (day % 4) * 100 - (day >= 10 ? 3100 : 0) - (day >= 26 ? 5300 : 0),
          "Other": 73900,
        ]
        let groups = mb.mapValues { GroupSize(files: 1, bytes: UInt64($0) * 1_000_000) }
        let report = Report(
          breakdown: [:], reasons: [:], files: 6, bytes: UInt64(mb.values.reduce(0, +)) * 1_000_000,
          links: 0, usersSkipped: false, skipped: 0, volumes: 1, categories: groups, issues: [],
          cancelled: false, complete: true, capacity: nil, available: nil)
        month.record(
          report, scope: scope,
          date: Calendar.current.date(byAdding: .day, value: day - 30, to: now)!, token: month.epoch
        )
      }
      let samples = month.points
      precondition(ScanInterval.segments(samples).map(\.count) == [14, 14])
      let bursts = [0, 5, 26160, 26550, 26557, 26560].map { seconds in
        Observation(
          id: UUID(), date: now.addingTimeInterval(Double(seconds - 26560)), scope: scope,
          bytes: ["Documents": 100])
      }
      precondition(ScanInterval.segments(bursts).map(\.count) == [2, 4])
      for gap in [3599, 3600, 3601, 16365, 26155] {
        let cluster = [0, 5, 5 + gap, 10 + gap].map { t in
          Observation(id: UUID(), date: now.addingTimeInterval(Double(t)), scope: scope,
            bytes: ["Documents": 100])
        }
        precondition(ScanInterval.segments(cluster).count == (gap < 3600 ? 1 : 2))
      }
      var cursor = HistorySelection()
      for point in bursts {
        cursor.preview = bursts.first?.id
        cursor.choose(point)
        precondition(cursor.displayed(in: bursts)?.id == point.id && cursor.preview == nil)
      }
      let dense = bursts.prefix(3).enumerated().map { i, point in
        ScanTargets.Mark(position: CGPoint(x: 28 + CGFloat(i) / 10, y: CGFloat(100 - i * 40)),
                         id: point.id, date: point.date)
      }
      for mark in dense {
        let click = CGPoint(x: 28, y: mark.position.y + 2)
        precondition(ScanTargets.hit(click, in: dense)?.id == mark.id)
      }
      precondition(ScanTargets.hit(.zero, in: []) == nil)
      precondition(ScanTargets.hit(CGPoint(x: 28, y: 60), in: [dense[0], dense[2]])?.id == dense[0].id)
      print("RC14 burst gap and exact pin selection passed")
      let ranked = ScanInterval.biggest(samples)
      precondition(ranked.count == 3 && ranked.first?.contributor?.id == "Developer")
      precondition(ranked.first?.net.delta == 6_965_000_000)
      precondition(ranked.last?.contributor?.id == "Caches" && ranked.last!.net.delta < 0)
      precondition(
        ScanInterval.biggest([first]).isEmpty && ScanInterval.biggest([last, first]).isEmpty)
      var clustered = ScanHistory(file: root.appendingPathComponent("bursts.json"), enabled: true)
      for point in bursts {
        clustered.record(report, scope: scope, date: point.date, token: clustered.epoch)
      }
      precondition(clustered.window(scope: scope, now: now).count == bursts.count)
      store.history = clustered
      try capture(store, "BurstCompactDark", width: 760, height: 520)
      try capture(store, "BurstStandard")
      store.history = month
      try capture(store, "MonthCompactDark", width: 760, height: 520)
      try capture(store, "MonthStandard")
      try capture(store, "MonthFull", width: 940, height: 1250)
      for dark in [true, false] {
        let history = HistoryView(store: store)
        let view = NSHostingView(
          rootView: VStack(alignment: .leading, spacing: 16) {
            history.frame(width: dark ? 460 : 650, height: dark ? 430 : 1120)
            if dark {
              Divider()
              history.mix(samples.last!)
            }
          }.padding(20).background(dark ? Color(nsColor: .windowBackgroundColor) : Color.white)
            .environment(\.colorScheme, dark ? .dark : .light))
        view.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        view.frame = NSRect(origin: .zero, size: view.fittingSize)
        view.layoutSubtreeIfNeeded()
        let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
        view.cacheDisplay(in: view.bounds, to: rep)
        let name = dark ? "HistoryAndCompositionDark" : "HistoryDashboard"
        try rep.representation(using: .png, properties: [:])!.write(
          to: URL(fileURLWithPath: "target/mac/" + name + ".png"))
      }
    }
    for wrong in [
      ScanScope(volume: "other", roots: scope.roots, classifier: 1),
      ScanScope(volume: scope.volume, roots: scope.roots, classifier: 1),
    ] {
      precondition(
        scope.mismatch(wrong) != nil && store.history.window(scope: wrong, now: Date()).isEmpty)
    }
    var partial = report
    partial.complete = false
    store.history.record(partial, scope: scope, date: Date(), token: store.history.epoch)
    store.scan()
    store.history.enabled = false
    store.history.enabled = true
    try await wait(store)
    store.scan()
    store.stop()
    try await wait(store)
    precondition(store.history.points.count == 2)
    let now = Date()
    for days in [7, 30, 90] {
      var boundary = ScanHistory(
        file: root.appendingPathComponent("window-\(days).json"), enabled: true)
      boundary.days = days
      let cutoff = now.addingTimeInterval(-Double(days) * 86400)
      for instant in [cutoff.addingTimeInterval(-1), cutoff, cutoff.addingTimeInterval(1), now] {
        boundary.record(report, scope: scope, date: instant, token: boundary.epoch)
      }
      let observed = boundary.window(scope: scope, now: now).map(\.date)
      precondition(observed == [cutoff, cutoff.addingTimeInterval(1), now])
    }
    print("Q11c exact growth, signed delta, ordered timestamps and inclusive cutoffs passed")
    let dates = root.appendingPathComponent("dates.json")
    var series = ScanHistory(file: dates, enabled: true)
    for day in [89, 25, 6] {
      series.record(
        report, scope: scope, date: now.addingTimeInterval(-Double(day) * 86400),
        token: series.epoch)
    }
    for (days, count) in [(7, 1), (30, 2), (90, 3)] {
      series.days = days
      precondition(series.window(scope: scope, now: now).count == count)
    }
    let later = now.addingTimeInterval(2 * 86400)
    precondition(ScanHistory(file: dates, enabled: false, now: later).points.count == 2)
    precondition(ScanHistory(file: dates, enabled: false).points.count == 2)
    try Data("bad".utf8).write(to: dates)
    precondition(ScanHistory(file: dates, enabled: true).failure != nil)
    var bad = ScanHistory(file: home, enabled: true)
    bad.erase()
    precondition(bad.failure != nil && fm.fileExists(atPath: doc.path))
    store.history.confirming = true
    store.history.confirming = false
    precondition(store.history.points.count == 2)
    try Data(count: 100).write(to: doc)
    store.scan()
    try await wait(store)
    let reversed = store.history.points.last!
    let shrink = reversed.changes(from: last).first { $0.id == "Documents" }!
    precondition(shrink.delta == -1_000_000 && shrink.label == "−" + size(1_000_000))
    precondition(reversed.date > last.date && shrink.after == first.bytes["Documents"])
    print("Q11c restored exact document baseline with negative delta")
    store.scan()
    store.history.erase()
    try await wait(store)
    precondition(store.history.points.isEmpty && !fm.fileExists(atPath: file.path))
    let restart = Store(defaults: prefs, home: home.path, historyFile: file)
    precondition(
      restart.history.enabled && restart.history.points.isEmpty
        && restart.plan.excluded == ["fixture"])
    precondition(store.canPlan && store.snapshot?.report.files == 1)
    store.remove(home.path)
    store.add([home])
    precondition(scope != store.historyScope && store.liveScope == nil)
    let old = store.historyScope
    try fm.moveItem(at: home, to: root.appendingPathComponent("HistoryMoved"))
    try fm.createDirectory(at: home, withIntermediateDirectories: true)
    precondition(old != store.historyScope)
    print("G01-G06 history privacy, comparisons, retention, erasure and scope passed")
  }
  @discardableResult @MainActor static func inspectAX(_ window: NSWindow, _ name: String) -> Int {
    var rows = 0
    func visit(_ object: Any, _ depth: Int) {
      guard depth < 24, let node = object as? NSObject else { return }
      func attribute(_ key: String) -> Any? {
        let selector = NSSelectorFromString("accessibilityAttributeValue:")
        guard node.responds(to: selector) else { return nil }
        return node.perform(selector, with: key)?.takeUnretainedValue()
      }
      let item = object as? NSAccessibilityProtocol
      let label =
        (attribute("AXDescription") as? String) ?? (attribute("AXTitle") as? String)
        ?? item?.accessibilityLabel() ?? item?.accessibilityTitle() ?? ""
      let role =
        (attribute("AXRole") as? String) ?? item?.accessibilityRole()?.rawValue ?? "unknown"
      if role == "AXRow" { rows += 1 }
      if name == "Receipt", role == "AXStaticText" {
        print("Receipt text", attribute("AXValue") as? String ?? label)
      }
      if !label.isEmpty || role == "AXTextField" || role == "AXSheet" {
        print("AX", name, role, label)
      }
      let children = (attribute("AXChildren") as? [Any]) ?? item?.accessibilityChildren() ?? []
      for child in children { visit(child, depth + 1) }
    }
    visit(window, 0)
    return rows
  }

  @MainActor static func receiptAX(_ store: Store) async throws {
    guard store.isDemo, ProcessInfo.processInfo.environment["DISKARD_WINDOW_QA"] == "1" else {
      return
    }
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 610, height: 450),
      styleMask: [.titled], backing: .buffered, defer: false)
    window.contentView = NSHostingView(rootView: Receipt(store: store))
    window.center()
    window.makeKeyAndOrderFront(nil)
    defer { window.orderOut(nil) }
    try await Task.sleep(for: .milliseconds(450))
    func tableIn(_ view: NSView) -> NSTableView? {
      if let table = view as? NSTableView { return table }
      for child in view.subviews {
        if let table = tableIn(child) { return table }
      }
      return nil
    }
    let table = tableIn(window.contentView!)!
    precondition(window.makeFirstResponder(table))
    let original = store.cleanup.records.map(\.id)
    for index in original.count > 1 ? [0, 1, 0] : [0] {
      let up = index < table.selectedRow
      let arrow = String(UnicodeScalar(up ? NSUpArrowFunctionKey : NSDownArrowFunctionKey)!)
      let event = NSEvent.keyEvent(
        with: .keyDown, location: .zero, modifierFlags: [.function, .numericPad],
        timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
        context: nil,
        characters: arrow, charactersIgnoringModifiers: arrow, isARepeat: false,
        keyCode: up ? 126 : 125)!
      window.sendEvent(event)
      try await Task.sleep(for: .milliseconds(90))
      precondition(table.selectedRowIndexes == IndexSet(integer: index))
    }
    precondition(original == store.cleanup.records.map(\.id))
    print("Receipt keyboard selection passed", original.count)
    let count = inspectAX(window, "Receipt")
    print("Receipt AX rows", count, "expected", store.cleanup.records.count)
    precondition(count == store.cleanup.records.count)
    let view = window.contentView!
    let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
    view.cacheDisplay(in: view.bounds, to: rep)
    try rep.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: "target/mac/Receipt-\(count)-\(store.cleanup.moved.count).png"))
  }

  @MainActor static func renderedDemo(_ store: Store, downloads: Bool = false) async throws {
    precondition(store.isDemo)
    let window = MatrixWindow(
      contentRect: NSRect(x: 0, y: 0, width: 940, height: 640), styleMask: [.titled, .resizable],
      backing: .buffered, defer: false)
    window.contentView = NSHostingView(
      rootView: Content(store: store).background(Color(nsColor: .windowBackgroundColor)))
    window.title = "Diskard · Demo fixture"
    window.center()
    window.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
    defer { window.orderOut(nil) }
    func settle() async throws { try await Task.sleep(for: .milliseconds(650)) }
    func snap(_ name: String) throws {
      let view = window.contentView!
      view.layoutSubtreeIfNeeded()
      let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
      view.cacheDisplay(in: view.bounds, to: rep)
      try rep.representation(using: .png, properties: [:])!.write(
        to: URL(fileURLWithPath: "target/mac/" + name + ".png"))
    }
    precondition(store.plan.items.count == 2)
    var filters = ItemQuery(
      category: "Documents", search: "notes", extension: "txt", minimum: 1, before: 10,
      sort: "Name", ascending: true)
    precondition(filters.filtering && filters.sortSymbol == "arrow.up")
    filters.resetFilters()
    precondition(!filters.filtering && filters.sort == "Name" && filters.ascending)
    let model = store.session(for: "Documents")
    let guide = store.index!.page(ItemQuery(category: "Documents", search: "Field guide.pdf"))!.rows
      .first { $0.name == "Field guide.pdf" }!
    model.query.search = "Field guide"
    model.load(store.index!)
    try await settle()
    model.notice = ""
    model.inspect(guide)
    for (suffix, width, height) in [
      ("Standard", 940, 640), ("Medium", 850, 572), ("Compact", 760, 520),
    ] {
      window.setContentSize(NSSize(width: width, height: height))
      for dark in [false, true] {
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        try await settle()
        let sizeName = (downloads ? "Downloads" : "") + suffix + (dark ? "Dark" : "Light")
        let bounds = window.contentView!.bounds.size
        print("Window matrix", sizeName, bounds)
        guard bounds == NSSize(width: width, height: height) else {
          print(
            "Unexpected viewport", sizeName, "expected", width, height, "actual", bounds,
            "screen", window.screen?.visibleFrame as Any)
          exit(1)
        }
        try snap("Window" + sizeName)
        if !downloads {
          store.selected = "History"
          try await settle()
          try snap("Trends" + sizeName)
          func plot(_ view: NSView) -> ScanTargets.Surface? {
            if let found = view as? ScanTargets.Surface { return found }
            for child in view.subviews { if let found = plot(child) { return found } }
            return nil
          }
          if sizeName == "StandardLight" {
            guard let target = plot(window.contentView!) else {
              print("Missing plot")
              exit(1)
            }
            let frame = target.convert(target.bounds, to: nil)
            print("Scan plot", frame, window.isKeyWindow)

            for (name, x) in [("First", frame.minX + 12), ("Last", frame.maxX - 12)] {
              for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                let click = NSEvent.mouseEvent(
                  with: type, location: NSPoint(x: x, y: frame.midY), modifierFlags: [],
                  timestamp: ProcessInfo.processInfo.systemUptime,
                  windowNumber: window.windowNumber, context: nil, eventNumber: 1, clickCount: 1,
                  pressure: 1)!
                if type == .leftMouseDown {
                  let hit = window.contentView!.superview?.hitTest(click.locationInWindow)
                  guard hit === target else {
                    print("Plot covered")
                    exit(1)
                  }
                  target.mouseDown(with: click)
                } else {
                  target.mouseUp(with: click)
                }
              }
              try await settle()
              let expected =
                name == "First" ? store.history.points.first : store.history.points.last
              guard target.selectedDate != nil, target.selectedDate == expected?.date else {
                print("Selection lost", name)
                exit(1)
              }
              print("Persistent selection", name)
              try snap("SelectedScan" + name)
            }
            let original = store.history
            let fixture = FileManager.default.temporaryDirectory.appendingPathComponent(
              UUID().uuidString)
            defer {
              store.history = original
              try? FileManager.default.removeItem(at: fixture)
            }
            for count in [2, 12, 20] {
              var sample = ScanHistory(file: fixture, enabled: true)
              sample.erase()
              sample.enabled = true
              sample.days = 90
              let now = Date()
              for i in 0..<count {
                let bytes = UInt64(10 + (i % 3)) * 1_000_000
                let report = Report(
                  breakdown: [:], reasons: [:], files: 1, bytes: bytes, links: 0,
                  usersSkipped: false, skipped: 0, volumes: 1,
                  categories: ["Documents": GroupSize(files: 1, bytes: bytes)],
                  issues: [], cancelled: false, complete: true, capacity: nil, available: nil)
                sample.record(
                  report, scope: store.historyScope!,
                  date: now.addingTimeInterval(Double(i - count) * 3 - (i == 0 ? 24 : 0)),
                  token: sample.epoch)
              }
              store.history = sample
              try await settle()
              sample.startID = sample.points.first!.id
              sample.endID = sample.points.last!.id
              store.history = sample
              try await settle()
              var selection = HistorySelection()
              let points = sample.points
              for pin in points {
                selection.pin = pin.id
                for preview in points {
                  selection.preview = HistoryView.nearest(preview.date, in: points)?.id
                  precondition(selection.displayed(in: points)?.id == preview.id)
                  selection.preview = nil
                  precondition(selection.displayed(in: points)?.id == pin.id)
                }
                selection.preview = UUID()
                precondition(selection.displayed(in: points)?.id == pin.id)
              }
              print("HT03 preview restoration pairs", count * count)
              for forward in [true, false] {
                let arrow = String(
                  UnicodeScalar(forward ? NSRightArrowFunctionKey : NSLeftArrowFunctionKey)!)
                for step in 0...count {
                  let event = NSEvent.keyEvent(
                    with: .keyDown, location: .zero,
                    modifierFlags: [.option, .function, .numericPad],
                    timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: window.windowNumber, context: nil, characters: arrow,
                    charactersIgnoringModifiers: arrow, isARepeat: false,
                    keyCode: forward ? 124 : 123)!
                  if !window.performKeyEquivalent(with: event) { window.sendEvent(event) }
                  try await Task.sleep(for: .milliseconds(120))
                  let index = forward ? min(count - 1, step) : max(0, count - 2 - step)
                  guard plot(window.contentView!)?.selectedDate == sample.points[index].date,
                    store.history.startID == sample.startID, store.history.endID == sample.endID
                  else {
                    print(
                      "RC04 failed", count, forward, step, index,
                      plot(window.contentView!)?.selectedDate as Any)
                    exit(1)
                  }
                }
              }
              print("RC04 keyboard traversal passed", count)
              // Derive the expected x coordinate from time, independent of the hit lookup.
              let first = sample.points[0].date
              let duration = sample.points[count - 1].date.timeIntervalSince(first)
              for point in sample.points.reversed() {
                guard let surface = plot(window.contentView!) else { exit(1) }
                let bounds = surface.convert(surface.bounds, to: nil).insetBy(
                  dx: HistoryView.plotInset, dy: 0)
                let fraction = point.date.timeIntervalSince(first) / duration
                let location = NSPoint(x: bounds.minX + fraction * bounds.width, y: bounds.midY)
                guard window.contentView?.superview?.hitTest(location) === surface else {
                  print("Covered History point", count, fraction)
                  exit(1)
                }
                for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                  let event = NSEvent.mouseEvent(
                    with: type, location: location, modifierFlags: [],
                    timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: window.windowNumber,
                    context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!
                  if type == .leftMouseDown {
                    surface.mouseDown(with: event)
                  } else {
                    surface.mouseUp(with: event)
                  }
                }
                try await Task.sleep(for: .milliseconds(160))
                guard plot(window.contentView!)?.selectedDate == point.date,
                  store.history.startID == sample.startID, store.history.endID == sample.endID
                else {
                  print("RC04 pointer mismatch", count, fraction)
                  exit(1)
                }
              }
              print("RC04 persistent pointer targets passed", count)
            }
          }
          do {
            let original = store.history
            let fixture = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer {
              store.history = original
              try? FileManager.default.removeItem(at: fixture)
            }
            var cluster = ScanHistory(file: fixture, enabled: true)
            cluster.erase()
            cluster.enabled = true
            cluster.days = 30
            let anchor = Date().addingTimeInterval(-7 * 86400)
            for i in 0...3 {
              let bytes = UInt64(10 + (i % 3)) * 1_000_000
              let report = Report(
                breakdown: [:], reasons: [:], files: 1, bytes: bytes, links: 0,
                usersSkipped: false, skipped: 0, volumes: 1,
                categories: ["Documents": GroupSize(files: 1, bytes: bytes)],
                issues: [], cancelled: false, complete: true, capacity: nil, available: nil)
              cluster.record(report, scope: store.historyScope!,
                date: anchor.addingTimeInterval(i == 3 ? 600000 : Double(i * 3)), token: cluster.epoch)
            }
            store.history = cluster
            try await settle()
            guard let chart = plot(window.contentView!), chart.marks.count == 4 else { exit(1) }
            let dense = chart.marks.sorted { $0.date < $1.date }.prefix(3)
            precondition(dense.last!.position.x - dense.first!.position.x < 1)
            precondition(dense.first!.position.y > dense.last!.position.y + 14)
            try snap("DenseHistory" + sizeName)
            for mark in dense {
              let local = CGPoint(x: dense.first!.position.x, y: mark.position.y)
              let click = NSEvent.mouseEvent(with: .leftMouseDown,
                location: chart.convert(local, to: nil), modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!
              precondition(window.contentView?.superview?.hitTest(click.locationInWindow) === chart)
              chart.mouseDown(with: click)
              try await Task.sleep(for: .milliseconds(180))
              precondition(plot(window.contentView!)?.selectedDate == mark.date)
            }
            print("RC30 vertically separated pins at one pixel passed", sizeName)
          }
          store.selected = "Applications"
          try await settle()
          let apps = store.session(for: "Applications").result
          precondition(apps?.bundles == 2 && apps?.bytes == 10_000_000_000)
          try snap("Apps" + sizeName)
          if sizeName == "CompactDark" {
            let session = store.session(for: "Applications")
            session.query.toggle(apps!.rows[0])
            session.load(store.index!)
            try await settle()
            precondition(session.result?.bundles == 2 && session.result!.rows.count > 2)
            try snap("AppsExpandedDark")
            session.query.search = "nothing-matches"
            session.load(store.index!)
            try await settle()
            precondition(session.result?.bundles == 0 && session.result?.rows.isEmpty == true)
            try snap("AppsEmptyDark")
            session.query.resetFilters()
            session.query.expanded.removeAll()
            session.query.ascending = true
            session.load(store.index!)
            try await settle()
            precondition(
              session.result?.rows.first?.name == "Sketchbook.app" && store.plan.items.count == 2)
            print("DS04 app expansion, empty query, clear and ascending size passed")
          }
        }
        store.selected = "Documents"
        try await settle()
        precondition(model.inspected?.path == guide.path)
        try snap("Inspector" + sizeName)
        if !downloads {
          let keys = store.plan.items.map(\.id)
          let original = model.query
          model.query.search = ""
          model.showFiles(true, in: store.index!)
          try await settle()
          guard let page = model.result, let first = page.rows.first,
            first.path == guide.path, first.identity == guide.identity,
            first.bytes == 42_500_000, page.rows.allSatisfy({ !$0.folder && $0.depth == 0 }),
            store.plan.items.map(\.id) == keys, window.contentView!.bounds.size == bounds
          else {
            print("RC08 largest file mismatch")
            exit(1)
          }
          try snap("Largest" + sizeName)
          model.query.search = original.search
          model.showFiles(false, in: store.index!)
          try await settle()
          precondition(model.query == original && store.plan.items.map(\.id) == keys)
          model.inspect(guide)
          try await settle()
          print("RC08 largest file and plan preserved", sizeName)
        }
        precondition(window.attachedSheet == nil, "Unexpected modal over inspector")
        inspectAX(window, sizeName)
        store.selected = nil
        try await settle()
      }
    }
    if downloads { return }
    model.focused = nil
    model.inspected = nil
    model.query.search = "Field notes"
    model.query.sort = "Name"
    model.load(store.index!)
    try await settle()
    model.query.page = 1
    model.load(store.index!)
    try await settle()
    model.lastControl = "search"
    store.selected = "Documents"
    try await settle()
    model.anchor = model.result!.rows[12].id
    try await settle()
    try snap("WindowSearch")
    func checkFocus() {
      let editor = window.firstResponder as? NSTextView
      precondition(editor?.string == "Field notes" && model.result?.page == 1)
      print(
        "Search restoration", editor?.string == "Field notes", model.result?.page as Any,
        model.lastControl as Any)
    }
    for range in [NSRange(location: 5, length: 0), NSRange(location: 6, length: 5)] {
      checkFocus()
      (window.firstResponder as! NSTextView).setSelectedRange(range)
      try await settle()
      print("offset", model.offset, "memory", model.editRanges, "window", model.editorWindow != nil)
      let offset = model.offset
      store.selected = nil
      try await settle()
      store.selected = "Documents"
      try await settle()
      checkFocus()
      let actual = (window.firstResponder as! NSTextView).selectedRange()
      print("Editor return", range, actual, offset, model.offset)
      precondition(actual == range && offset > 0 && abs(offset - model.offset) < 2)
    }
    try snap("WindowReturn")
    // Category shortcuts follow the current scan's size order.
    let digitCodes: [UInt16] = [18, 19, 20, 21, 23, 22, 26, 28, 25]
    guard let slot = store.snapshot?.report.slices.firstIndex(where: { $0.id == "Documents" }),
      digitCodes.indices.contains(slot) else { fatalError("Documents shortcut missing") }
    let digit = String(slot + 1), digitCode = digitCodes[slot]
    print("Sample Documents shortcut", digit)
    for trial in 1...13 {
      let editor = window.firstResponder as! NSTextView
      editor.setSelectedRange(NSRange(location: 2, length: 3))
      store.selected = nil
      if trial <= 10 {
        try await settle()
        store.openCategory("Documents", window: window)
      } else {
        // The detail is still mounted for this event turn. Exercise actual shortcut dispatch.
        let shortcut = NSEvent.keyEvent(
          with: .keyDown, location: .zero, modifierFlags: .command,
          timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
          context: nil, characters: digit, charactersIgnoringModifiers: digit, isARepeat: false,
          keyCode: digitCode)!
        guard window.performKeyEquivalent(with: shortcut) else {
          print("Documents shortcut unavailable during transition", trial)
          exit(1)
        }
      }
      let event = NSEvent.keyEvent(
        with: .keyDown, location: .zero, modifierFlags: [],
        timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
        context: nil, characters: "x", charactersIgnoringModifiers: "x", isARepeat: false,
        keyCode: 7)!
      window.sendEvent(event)
      try await settle()
      guard store.selected == "Documents", model.query.search == "Fix notes" else {
        print("No-wait failure", trial, model.lastControl as Any, window.isKeyWindow)
        exit(1)
      }
      print("Immediate edit passed", trial)
      let current = window.firstResponder as! NSTextView
      current.insertText(
        "Field notes", replacementRange: NSRange(location: 0, length: current.string.utf16.count))
      try await settle()
      model.query.page = 1
      model.load(store.index!)
      try await settle()
      checkFocus()
    }
    for dark in [false, true] {
      window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
      window.contentView = NSHostingView(
        rootView: StorageSidebar(store: store)
          .frame(width: 185, height: 520).background(Color(nsColor: .windowBackgroundColor)))
      window.setContentSize(NSSize(width: 185, height: 520))
      try await settle()
      try snap(dark ? "SidebarDark" : "SidebarLight")
    }
    store.selected = nil
  }
  @MainActor static func discoveryButtons() async throws {
    let store = Store(defaults: nil, isDemo: true)
    store.scanMac()
    try await wait(store)
    for row in store.suggestions { store.chooseItem(row, true) }
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 560, height: 410), styleMask: [.titled],
      backing: .buffered, defer: false)
    window.center()
    window.makeKeyAndOrderFront(nil)
    defer { window.orderOut(nil) }
    func settle() async throws { try await Task.sleep(for: .milliseconds(600)) }
    func snap(_ name: String) throws {
      let view = window.contentView!
      view.layoutSubtreeIfNeeded()
      let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
      view.cacheDisplay(in: view.bounds, to: rep)
      try rep.representation(using: .png, properties: [:])!.write(
        to: URL(fileURLWithPath: "target/mac/" + name + ".png"))
    }
    let discovered = try Discovery.find(
      store.index!, categories: Array(store.snapshot!.report.categories.keys), home: nil,
      demo: true, duplicates: false)
    let movie = discovered[0].file
    for excluded in [false, true] {
      if !excluded {
        store.plan.hide(movie, false)
        window.contentView = NSHostingView(
          rootView: StorageTools(store: store, initialTab: 1, initialResults: discovered)
            .background(
              Color(nsColor: .windowBackgroundColor)))
        window.setContentSize(NSSize(width: 560, height: 410))
        try await settle()
      }
      precondition(store.plan.hidden(movie) == excluded)
      try snap(excluded ? "LargeHidden" : "LargeVisible")
      func find(_ view: NSView) -> VisibilityButton.Control? {
        if let button = view as? VisibilityButton.Control,
          button.accessibilityIdentifier() == "discovery-visibility-" + movie.fingerprint
        {
          return button
        }
        for child in view.subviews { if let button = find(child) { return button } }
        return nil
      }
      let arrow = String(UnicodeScalar(NSDownArrowFunctionKey)!)
      let down = NSEvent.keyEvent(
        with: .keyDown, location: .zero,
        modifierFlags: [.option, .function, .numericPad],
        timestamp: ProcessInfo.processInfo.systemUptime,
        windowNumber: window.windowNumber, context: nil, characters: arrow,
        charactersIgnoringModifiers: arrow, isARepeat: false, keyCode: 125)!
      guard window.performKeyEquivalent(with: down) else {
        print("No Option Down")
        exit(1)
      }
      try await settle()
      guard let button = find(window.contentView!), window.firstResponder === button,
        button.accessibilityLabel() == (excluded ? "Unhide " : "Hide ") + movie.actionName
      else {
        print("Discovery button unavailable")
        exit(1)
      }
      if !excluded {
        guard window.performKeyEquivalent(with: down) else { exit(1) }
        try await settle()
        precondition(
          (window.firstResponder as? VisibilityButton.Control)?.rowKey == discovered[1].id)
        let upArrow = String(UnicodeScalar(NSUpArrowFunctionKey)!)
        let up = NSEvent.keyEvent(
          with: .keyDown, location: .zero, modifierFlags: down.modifierFlags,
          timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
          context: nil, characters: upArrow, charactersIgnoringModifiers: upArrow, isARepeat: false,
          keyCode: 126)!
        guard window.performKeyEquivalent(with: up) else { exit(1) }
        try await settle()
        precondition(window.firstResponder === button)
      }
      let space = NSEvent.keyEvent(
        with: .keyDown, location: .zero, modifierFlags: [],
        timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
        context: nil, characters: " ", charactersIgnoringModifiers: " ", isARepeat: false,
        keyCode: 49)!
      window.sendEvent(space)
      try await settle()
      precondition(store.plan.hidden(movie) != excluded && store.plan.items.count == 2)
      if !excluded {
        guard (window.firstResponder as? NSButton)?.title == "Show hidden" else {
          print("Missing Show hidden focus")
          exit(1)
        }
        window.sendEvent(space)
        try await settle()
      }
      print("Discovery Space passed", excluded)
    }
    store.plan.hide(movie, false)
    precondition(!store.plan.hidden(movie) && store.plan.items.count == 2)
  }
  @MainActor static func demoMode(_ root: URL) async throws {
    let suite = "org.diskard.demo.tests." + UUID().uuidString
    let prefs = UserDefaults(suiteName: suite)!
    defer { prefs.removePersistentDomain(forName: suite) }
    let file = root.appendingPathComponent("sample.json")
    let real = root.appendingPathComponent("Real.txt")
    let marker = Data("preserve".utf8)
    try marker.write(to: real)
    prefs.set([root.path: marker], forKey: "folders")
    prefs.set(true, forKey: "refreshOnLaunch")
    prefs.set(true, forKey: "needsReconciliation")
    prefs.set(marker, forKey: "summary.v1")
    prefs.set(["private"], forKey: "hidden.v1")
    let session = Session(arguments: [], defaults: prefs, historyFile: file)
    precondition(session.store == nil)
    session.start(demo: true)
    let store = session.store!
    session.start(demo: false)
    precondition(session.store === store && store.isDemo)
    store.launch()
    store.add([root])
    precondition(!store.accept([root], replacing: nil, startup: false))
    precondition(
      store.locations.isEmpty && store.expired.isEmpty && store.worker == nil
        && store.plan.excluded.isEmpty && store.message.isEmpty)
    store.history.enabled = true
    store.remember = true
    store.scanMac()
    store.stop()
    try await wait(store)
    precondition(store.history.points.isEmpty && store.index == nil)
    store.scanMac()
    try await wait(store)
    let base = store.snapshot!.report
    let demoMatches = try Discovery.find(
      store.index!, categories: Array(base.categories.keys), home: nil, demo: true, duplicates: true
    )
    precondition(demoMatches.count == 2 && demoMatches.allSatisfy { $0.keep != nil })
    let protected = demoMatches[0].keep!
    let selectedMatch = demoMatches[0]
    precondition(
      selectedMatch.keeperState(in: store.plan).label == "Keep if included · " + protected.path)
    store.chooseItem(selectedMatch.file, true)
    precondition(
      selectedMatch.keeperState(in: store.plan).label?.contains("without a protected copy") == true)
    store.chooseItem(protected, true)
    precondition(store.plan.conflictingIDs.isEmpty)
    precondition(!store.plan.comparisonRan)
    store.plan.rememberMatches(demoMatches)
    precondition(store.plan.comparisonRan)
    var newScan = store.plan
    newScan.forgetMatches()
    precondition(!newScan.comparisonRan && newScan.conflictingIDs.isEmpty)
    let pair: Set<String> = [protected.key, selectedMatch.file.key]
    precondition(store.plan.conflictingIDs == pair)
    store.reviewPlan()
    store.plan.validate()
    precondition(!store.plan.checked)
    store.confirmMove()
    precondition(!store.cleanup.running && store.demo.removed.isEmpty)
    store.plan.reviewing = false
    precondition(!selectedMatch.keeperState(in: store.plan).blocked)
    store.chooseItem(selectedMatch.file, false)
    precondition(selectedMatch.keeperState(in: store.plan).blocked)
    store.plan.clear()
    for first in [protected, selectedMatch.file] {
      let second = first.key == protected.key ? selectedMatch.file : protected
      store.chooseItem(first, true)
      store.chooseItem(second, true)
      store.reviewPlan()
      store.plan.validate()
      precondition(store.plan.conflictingIDs == pair && !store.plan.checked)
      store.plan.remove(first.key)
      store.plan.validate()
      precondition(store.plan.conflictingIDs.isEmpty && store.plan.checked)
      store.plan.clear()
    }
    print("RC17 scan-scoped conflict blocks both orders and permits either removal")
    precondition(Discovery.visibilityHint(total: 1, visible: 0)?.contains("Show hidden") == true)
    precondition(Discovery.visibilityHint(total: 0, visible: 0) == nil)
    precondition(Discovery.visibilityHint(total: 2, visible: 1) == nil)
    precondition([0, 1, 2].map(exactBytes) == ["0 bytes", "1 byte", "2 bytes"])
    precondition(skippedSummary(shown: 1, total: 1) == "Showing 1 skipped location")
    precondition(skippedSummary(shown: 1, total: 2) == "Showing 1 of 2 locations")
    store.plan.add(PlannedItem(row: selectedMatch.file, cache: false, keep: protected))
    precondition(selectedMatch.keeperState(in: store.plan).label == "Keep · " + protected.path)
    guard store.candidate(selectedMatch.file)?.keep?.key == protected.key else {
      print("RC17 inspector lost the plan keeper")
      exit(1)
    }
    precondition(
      store.candidate(protected) == nil
        && store.lockReason(protected) == "Your plan keeps this copy.")
    store.plan.clear()
    precondition(!store.retainedByPlan(protected) && store.candidate(protected) != nil)
    precondition(store.candidate(selectedMatch.file)?.keep == nil)
    print("RC17-RC19 keeper, hidden results and exact counts passed")
    for dark in [false, true] {
      let view = NSHostingView(
        rootView: StorageTools(store: store).background(Color(nsColor: .windowBackgroundColor)))
      view.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
      view.frame = NSRect(x: 0, y: 0, width: 560, height: 410)
      view.layoutSubtreeIfNeeded()
      let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
      view.cacheDisplay(in: view.bounds, to: rep)
      try rep.representation(using: .png, properties: [:])!.write(
        to: URL(fileURLWithPath: "target/mac/Map" + (dark ? "Dark" : "Light") + ".png"))
    }
    precondition(
      base.files > 200 && base.categories.count == 8 && base.complete
        && store.suggestions.count == 2)
    precondition(
      base.artifacts!.contains { $0.kind == "xcode" }
        && base.artifacts!.contains { $0.kind == "backup" })
    precondition(base.categories.values.reduce(UInt64(0)) { $0 + $1.bytes } == base.bytes)
    var query = ItemQuery(category: "Documents")
    query.search = "Notes.txt"
    let rows = store.index!.page(query)!.rows.filter { !$0.folder }
    precondition(rows.count == 2)
    precondition(Set(rows.map(\.actionName)).count == 2)
    precondition(store.offersSuggestions)
    precondition(Set(store.suggestions.map(\.actionName)).count == 2)
    for pair in [rows, store.suggestions] {
      let equal = pair.map {
        ItemRow(
          path: $0.path, depth: 0, folder: false, expanded: false, files: 1, bytes: 100,
          modified: nil, identity: nil)
      }
      precondition(
        equal[0].planName == equal[1].planName && equal[0].actionName != equal[1].actionName)
    }
    let collision = Change(id: "Documents", before: 3_860_000_000, after: 3_861_000_000)
    precondition(collision.endpoints.contains("bytes"))
    precondition(Outcome.failed.description(demo: true) == "Simulated failure. Choose Review remaining to retry.")
    precondition(!Outcome.failed.description(demo: true).contains("access"))
    precondition(Outcome.failed.description(demo: false).contains("access"))
    precondition(Set(rows.map(\.sampleExcerpt)).count == 2)
    precondition(rows.first { $0.bytes == 7 }!.sampleExcerpt.utf8.count == 7)
    let sample = rows.first { $0.path.hasPrefix(DemoLibrary.downloads) }!
    let sessionModel = store.session(for: "Documents")
    for control in ["search", "extension", sample.path] {
      sessionModel.lastControl = control
      precondition(sessionModel.returningControl([sample.path]) == control)
    }
    precondition(sessionModel.returningControl([]) == "search")
    sessionModel.inspect(sample)
    sessionModel.open(sample, quickLook: true)
    precondition(sessionModel.demoPanel == "Sample preview" && sessionModel.preview == nil)
    sessionModel.open(sample, quickLook: false)
    precondition(sessionModel.demoPanel == "Sample location" && sessionModel.preview == nil)
    sessionModel.demoPanel = nil
    query.search = "Field notes"
    query.page = 1
    precondition(store.index!.page(query)!.page == 1)
    let personal = store.index!.page(query)!.rows.first { !$0.folder }!
    store.chooseItem(personal, true)
    precondition(store.plan.items.map(\.id) == [personal.key])
    store.chooseItem(personal, false)
    store.growSample()
    try await wait(store)
    precondition(
      store.history.points.count == 2 && store.snapshot!.report.bytes == base.bytes + 1_000_000)
    store.chooseItem(protected, true)
    store.chooseItem(selectedMatch.file, true)
    precondition(store.plan.items.count == 2 && store.plan.conflictingIDs.isEmpty)
    store.plan.clear()
    let before = store.snapshot!.report.bytes
    let entries = store.suggestions
    for row in entries { store.plan.hide(row, true) }
    precondition(store.offersSuggestions && store.suggestionStatus == "All suggestions are hidden.")
    precondition(store.suggestionLink == "Review hidden (2)")
    store.stageCacheBatch()
    precondition(store.plan.items.isEmpty)
    store.plan.restoreSuggestions()
    store.plan.hide(entries[0], true)
    store.stageCacheBatch()
    store.stageCacheBatch()
    precondition(store.plan.items.map(\.id) == [entries[1].key] && !store.plan.checked)
    store.plan.clear()
    store.plan.restoreSuggestions()
    precondition(store.plan.items.isEmpty && store.plan.bytes == 0)
    let small = entries.first { $0.bytes == 850_000_000 }!
    store.chooseItem(small, true)
    precondition(
      store.plan.items.count == 1 && store.plan.bytes == small.bytes
        && store.plan.estimate.hasPrefix(size(small.bytes)))
    store.plan.clear()
    for row in entries { store.chooseItem(row, true) }
    precondition(
      store.plan.items.count == 2 && store.plan.bytes == 2_850_000_000
        && store.plan.estimate.hasPrefix(size(store.plan.bytes)))
    print("Q08b selection counts 0/1/2 and MB/GB estimates reconcile")
    precondition(store.plan.estimate.contains("to Demo Trash"))
    if ProcessInfo.processInfo.environment["DISKARD_WINDOW_QA"] == "1" {
      try await renderedDemo(store)
      print("Starting Downloads window matrix")
      let samples = Store(defaults: nil, isDemo: true)
      samples.useSample(DemoLibrary.downloads)
      try await wait(samples)
      let documents = samples.index!.page(ItemQuery(category: "Documents", search: "."))!
      for item in documents.rows where !item.folder { samples.chooseItem(item, true) }
      try await renderedDemo(samples, downloads: true)
      samples.reviewPlan()
      samples.plan.validate()
      samples.confirmMove()
      for _ in 0..<200 where samples.cleanup.running {
        try await Task.sleep(for: .milliseconds(10))
      }
      try await wait(samples)
      precondition(samples.cleanup.moved.count == 2)
      try await receiptAX(samples)
    }
    for style in ["Light", "Dark"] {
      try capture(store, "B5Compact" + style, width: 760, height: 520)
      try capture(store, "B5Standard" + style)
    }
    store.reviewPlan()
    store.plan.reviewing = false
    store.confirmMove()
    precondition(store.demo.removed.isEmpty && store.plan.items.count == 2)
    store.demo.failNext = true
    store.reviewPlan()
    store.plan.validate()
    store.confirmMove()
    precondition(store.cleanup.running)
    for _ in 0..<200 where store.cleanup.running { try await Task.sleep(nanoseconds: 10_000_000) }
    try await wait(store)
    precondition(
      store.cleanup.retryable.count == 1 && store.cleanup.moved.count == 1
        && store.history.points.count == 2)
    precondition(size(0) == "0 B")
    var failed = store.cleanup
    failed.records = failed.retryable
    for available in [false, true] {
      precondition(!failed.recovery(demo: true, canRestore: available).contains("Restore"))
    }
    precondition(store.cleanup.recovery(demo: true, canRestore: true).contains("Restore"))
    precondition(!store.cleanup.recovery(demo: true, canRestore: false).contains("Restore"))
    failed.records[0].result = .uncertain
    precondition(failed.recovery(demo: false, canRestore: false).contains("Check Trash"))
    precondition(store.snapshot!.report.bytes + store.cleanup.bytes == before)
    for record in store.cleanup.records {
      let label = record.spokenOutcome(demo: true)
      precondition(label.components(separatedBy: record.item.row.path).count == 2)
      precondition(label.components(separatedBy: size(record.item.row.bytes)).count == 2)
    }
    try await receiptAX(store)
    store.retryFailures()
    store.plan.validate()
    store.confirmMove()
    for _ in 0..<200 where store.cleanup.running { try await Task.sleep(nanoseconds: 10_000_000) }
    try await wait(store)
    try await receiptAX(store)
    precondition(store.cleanup.recovery(demo: true, canRestore: true).contains("Restore"))
    precondition(store.demo.removed.count == 2 && store.suggestions.isEmpty)
    let reopened = Session(arguments: ["--demo"], defaults: prefs, historyFile: file).store!
    precondition(
      reopened.isDemo && reopened.restored && reopened.demo.removed.count == 2
        && reopened.history.points.count == 2)
    reopened.restoreDemo()
    try await wait(reopened)
    precondition(reopened.snapshot!.report.bytes == before && reopened.suggestions.count == 2)
    reopened.useSample(DemoLibrary.mac, partial: true)
    try await wait(reopened)
    precondition(
      !reopened.canPlan && reopened.history.points.count == 2
        && reopened.snapshot!.report.skipped == 1)
    reopened.useSample(DemoLibrary.cloud)
    try await wait(reopened)
    var cloudQuery = ItemQuery(category: "Documents")
    cloudQuery.flat = true
    let controls = reopened.index!.page(cloudQuery)!.rows
    precondition(Set(controls.map(\.name)) == ["Local.txt", "Downloaded.txt", "Online only.txt"])
    for row in controls {
      let model = Investigation("Documents", isDemo: true)
      model.inspect(row)
      model.open(row, quickLook: true)
      precondition((model.demoPanel != nil) == (row.name != "Online only.txt"))
      precondition((reopened.candidate(row) != nil) == (row.name == "Local.txt"))
      precondition(model.preview == nil)
    }
    print("RC24 local, downloaded and online-only simulation passed")
    reopened.useSample(DemoLibrary.empty)
    try await wait(reopened)
    precondition(reopened.snapshot!.report.files == 0)
    precondition(!reopened.offersSuggestions)
    print("B5A-E identity, focus, empty, move semantics, retry and precision passed")
    reopened.resetDemo()
    precondition(
      !reopened.started && reopened.history.points.isEmpty && !reopened.history.enabled
        && reopened.demo.growth == 0)
    let unchanged = try Data(contentsOf: real)
    precondition(
      unchanged == marker && prefs.bool(forKey: "needsReconciliation")
        && prefs.data(forKey: "summary.v1") == marker && prefs.bool(forKey: "refreshOnLaunch")
        && prefs.stringArray(forKey: "hidden.v1") == ["private"]
        && prefs.dictionary(forKey: "folders")?[root.path] as? Data == marker)
    print(
      "DM01-DM03 demo isolation, navigation, change, history, failure, retry, restore and reset passed"
    )
  }
  @MainActor static func expansion(_ root: URL) async throws {
    precondition(
      [0, 1, 2].map(exclusionCount) == ["0 hidden entries", "1 hidden entry", "2 hidden entries"])
    let now: Int64 = 90 * 86400
    precondition(!Discovery.qualifies(bytes: 99_999_999, installer: true, modified: 0, now: now))
    precondition(Discovery.qualifies(bytes: 100_000_000, installer: false, modified: nil, now: now))
    precondition(Discovery.qualifies(bytes: 1, installer: true, modified: -1, now: now))
    let home = root.appendingPathComponent("Discover")
    let docs = home.appendingPathComponent("Documents")
    let fm = FileManager.default
    try fm.createDirectory(at: docs, withIntermediateDirectories: true)
    for name in ["one.txt", "two.txt", "bad.txt"] {
      try Data((name == "bad.txt" ? "bbbb" : "aaaa").utf8).write(
        to: docs.appendingPathComponent(name))
    }
    let cloud = docs.appendingPathComponent("remote.ICLOUD")
    try fm.createDirectory(at: cloud, withIntermediateDirectories: false)
    let placeholders = [
      cloud.appendingPathComponent("copy.txt"), docs.appendingPathComponent(".copy.txt.icloud"),
    ]
    for url in placeholders {
      try Data("aaaa".utf8).write(to: url)
      try fm.setAttributes(
        [.modificationDate: Date(timeIntervalSince1970: 1_000_000_000)], ofItemAtPath: url.path)
    }
    let old = docs.appendingPathComponent("old.dmg")
    try Data("installer".utf8).write(to: old)
    try fm.setAttributes(
      [.modificationDate: Date(timeIntervalSince1970: 1_000_000_000)], ofItemAtPath: old.path)
    let store = Store(defaults: nil, home: home.path)
    store.add([home])
    store.interval = 1
    store.tick(.distantFuture)
    try await wait(store)
    let report = store.snapshot!.report
    let categories = Array(report.categories.keys)
    let index = store.index!
    let indexed = categories.flatMap { index.page(ItemQuery(category: $0, inventory: true))!.rows }
    var unexpectedReads = 0
    for url in placeholders {
      guard let row = indexed.first(where: { $0.path == url.path }) else {
        fatalError("Missing synthetic marker")
      }
      precondition(row.access() == .unavailable)
      precondition(!Planning.allowed(row, home: home.path, cache: false))
      if (try? Discovery.digest(row)) != nil {
        print("RC24 duplicate reader accepted", url.lastPathComponent)
        unexpectedReads += 1
      }
      if XcodeEvidence.oldFile(url, limit: 10) != nil {
        print("RC24 metadata reader accepted", url.lastPathComponent)
        unexpectedReads += 1
      }
    }
    guard unexpectedReads == 0 else { exit(1) }
    precondition(XcodeEvidence.oldFile(old, limit: 10) == Data("installer".utf8))
    print("RC24 reader boundary and local control passed")
    print("RC02 leaf and ancestor markers unavailable")
    let matches = try Discovery.find(
      index, categories: categories, home: home.path, demo: false, duplicates: true)
    precondition(matches.count == 1 && matches[0].file.name == "two.txt")
    let large = try Discovery.find(
      index, categories: categories, home: home.path, demo: false, duplicates: false)
    precondition(large.map { $0.file.name } == ["old.dmg"])
    let keeper = matches[0].keep!
    let duplicate = PlannedItem(row: matches[0].file, cache: false, keep: keeper)
    precondition(duplicate.risk.contains("retained") && !duplicate.risk.contains("only copy"))
    store.plan.add(PlannedItem(row: matches[0].file, cache: false, keep: keeper))
    store.chooseItem(keeper, true)
    store.tick(.distantFuture)
    precondition(store.plan.items.count == 1 && store.worker == nil)
    try Data("edit".utf8).write(to: keeper.url)
    store.plan.validate()
    precondition(!store.plan.checked && !store.plan.invalid.isEmpty)
    store.interval = 0
    precondition(store.nextScan == nil)
    let tiles = StorageTools.tiles(report.slices, in: CGRect(x: 0, y: 0, width: 100, height: 100))
    precondition(abs(tiles.reduce(0.0) { $0 + $1.1.width * $1.1.height } - 10000) < 0.01)
    print("EX01-04 exact comparison, keeper, old installer, scheduling and map passed")
  }
  @MainActor static func main() async throws {
    let delegate = FixtureDelegate()
    NSApplication.shared.delegate = delegate
    defer { withExtendedLifetime(delegate) {} }
    let fm = FileManager.default
    let root = URL(fileURLWithPath: "/private/tmp").appendingPathComponent(
      UUID().uuidString)
    let a = root.appendingPathComponent("Empty")
    let b = root.appendingPathComponent("Samples")
    for url in [a, b] { try fm.createDirectory(at: url, withIntermediateDirectories: true) }
    defer { try? fm.removeItem(at: root) }
    precondition(
      [UInt64(0), 1, 2].map(examinedCount) == [
        "0 entries examined", "1 entry examined", "2 entries examined",
      ])
    try launchContrast()
    try await expansion(root)
    let probe = Store(defaults: nil)
    var refreshes = 0
    let observer = probe.objectWillChange.sink { refreshes += 1 }
    var ticks = 0
    let counter = probe.progress.objectWillChange.sink { ticks += 1 }
    for value in 1...1000 { probe.progress.visited = UInt64(value) }
    precondition(probe.visited == 1000 && ticks == 1000 && refreshes == 0)
    print("Progress updates triggered", refreshes, "store changes")
    probe.worker = Worker()
    precondition(refreshes == 1)
    withExtendedLifetime((observer, counter)) {}
    try await demoMode(root)
    try await storageCoverage(root)
    try await planning(root)
    try await artifacts(root)
    try await history(root)
    precondition(HistoryView.nearest(Date(), in: []) == nil)
    try await identityFixture(root)
    if ProcessInfo.processInfo.environment["DISKARD_CACHE_BENCH"] == "1" {
      try compareSuggestions(root)
    }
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
    scope.started = true
    scope.locations.removeFirst()
    try capture(scope, "Returning", width: 760, height: 520)
    scope.locations.append(Location(url: a, scoped: false))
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
    precondition(!ItemRow.resident(flags: UInt32(bitPattern: SF_DATALESS) | 1, name: "file.txt"))
    precondition(!ItemRow.resident(flags: 0, name: ".file.txt.icloud"))
    for status: URLUbiquitousItemDownloadingStatus? in [nil, .notDownloaded] {
      precondition(!ItemRow.canOpen(local: true, readable: true, ubiquitous: true, status: status))
    }
    precondition(!ItemRow.canOpen(local: false, readable: true, ubiquitous: false, status: nil))
    precondition(!ItemRow.canOpen(local: true, readable: false, ubiquitous: false, status: nil))
    precondition(ItemRow.canOpen(local: true, readable: true, ubiquitous: true, status: .current))
    print("C06 simulated cloud metadata gates passed")
    let nested = a.appendingPathComponent("Downloads/Installers")
    try fm.createDirectory(at: nested, withIntermediateDirectories: true)
    let demo = nested.appendingPathComponent("demo.txt")
    let other = a.appendingPathComponent("demo.txt")
    try Data("hello".utf8).write(to: demo)
    try Data([1]).write(to: other)
    try fm.setAttributes(
      [.modificationDate: Date(timeIntervalSince1970: 1000)], ofItemAtPath: demo.path)
    let test = Store(defaults: defaults)
    test.add([a])
    test.scan()
    try await wait(test)
    let index = test.index!
    test.selected = "Documents"
    let session = test.session(for: "Documents")
    var q = session.query
    let top = index.page(q)!
    precondition(top.files == 2 && top.rows.count == 3)
    q.toggle(top.rows[1])
    q.toggle(index.page(q)!.rows[2])
    let deep = index.page(q)!
    precondition(deep.rows.count == 5)
    q.toggle(deep.rows[1])
    precondition(index.page(q)!.rows.count == 3)
    q.search = "DEMO"
    q.extension = "txt"
    q.before = 2000
    q.minimum = 2
    let filtered = index.page(q)!
    precondition(filtered.files == 1 && filtered.bytes == 5)
    let item = filtered.rows.last!
    precondition(
      item.path == demo.path && item.previewType && item.access() == .local,
      "\(item) \(demo.path) \(item.access())")
    q.before = nil
    q.minimum = 0
    for sort in ["Size", "Modified", "Name"] {
      q.sort = sort
      q.ascending = true
      let left = index.page(q)!.rows[1].path
      q.ascending = false
      precondition(index.page(q)!.rows[1].path != left)
    }
    session.query = q
    q.focus = nil
    session.load(index)
    while session.busy { try await Task.sleep(nanoseconds: 10_000_000) }
    session.inspect(item)
    try capture(test, "Explorer")
    test.selected = "Developer"
    test.selected = "Documents"
    precondition(test.session(for: "Documents").query == q)
    try Data([2, 3]).write(to: demo, options: .atomic)
    session.open(item, quickLook: true)
    precondition(session.preview == nil && session.access == .changed)
    try fm.removeItem(at: demo)
    try fm.createSymbolicLink(at: demo, withDestinationURL: other)
    precondition(item.access() == .changed)
    test.scan()
    try await wait(test)
    session.load(test.index!)
    while session.busy { try await Task.sleep(nanoseconds: 10_000_000) }
    precondition(session.focused == a.path && !session.notice.isEmpty)
    test.remove(a.path)
    try fm.removeItem(at: nested.deletingLastPathComponent())
    try fm.removeItem(at: other)
    print("Explorer tree, combined filters, sorting, stale identity and ancestor recovery passed")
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
    precondition(first.report.ringCategory(CGPoint(x: 122, y: 66)) == "Archives & installers")
    precondition(first.report.ringCategory(CGPoint(x: 10, y: 66)) == "Documents")
    precondition(first.report.ringCategory(CGPoint(x: 66, y: 66)) == nil)
    try capture(store, "Overview")
    print("B03 B06 cancellation, retry and chart selection passed")
    try Data([1]).write(to: b.appendingPathComponent("new.txt"))
    store.selected = "Developer"
    store.scan()
    precondition(store.selected == "Developer" && store.worker != nil)
    store.remove(b.path)
    precondition(store.locations.count == 1)
    store.selected = nil
    try capture(store, "Refreshing")
    store.selected = "Documents"
    try await wait(store)
    precondition(store.selected == "Documents")
    store.selected = nil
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
    precondition(store.snapshot!.report.reasons.values.reduce(0, +) == 1)
    try capture(store, "Partial", width: 760, height: 520)
    try fm.moveItem(at: root.appendingPathComponent("Moved"), to: b)
    store.scan()
    try await wait(store)
    precondition(
      !store.stale && store.snapshot?.report.complete == true && store.snapshot?.report.files == 5)
    for name in ["Editor", "Browser"] {
      let dir = b.appendingPathComponent(name + ".app/Contents")
      try fm.createDirectory(at: dir, withIntermediateDirectories: true)
      try Data(repeating: 1, count: name.count * 2000).write(to: dir.appendingPathComponent("main"))
    }
    store.scan()
    try await wait(store)
    let groups = store.snapshot!.report.breakdown["Applications"]!
    precondition(groups.count == 2 && groups.first!.path.hasSuffix("Browser.app"))
    store.selected = "Applications"
    let applications = store.session(for: "Applications")
    applications.load(store.index!)
    for _ in 0..<200 where applications.busy { try await Task.sleep(for: .milliseconds(25)) }
    precondition(!applications.busy && applications.result?.bundles == 2)
    try capture(store, "Applications", width: 760, height: 520)
    store.selected = nil
    precondition(defaults.data(forKey: "summary.v1") == nil)
    // Command-line tests may have no security-scoped bookmark entitlement.
    // Exercise the expired case here and real cross-process grants in Sandbox.swift.
    defaults.set([b.path: Data([1, 2])], forKey: "folders")
    let saving = Store(defaults: defaults)
    saving.finish(store.snapshot?.report, paths: [b.path])
    saving.remember = true
    let data = defaults.data(forKey: "summary.v1")!
    let previous = try JSONDecoder().decode(LastSummary.self, from: data)
    precondition(previous.report.breakdown.isEmpty && previous.report.issues.isEmpty)
    let restart = Store(defaults: defaults)
    precondition(
      restart.restored && restart.stale
        && restart.snapshot?.report.bytes == store.snapshot?.report.bytes)
    restart.autoRefresh = true
    restart.launch()
    precondition(restart.worker == nil)
    restart.remember = false
    precondition(restart.snapshot == nil && defaults.data(forKey: "summary.v1") == nil)
    saving.remember = true
    saving.remove(b.path)
    precondition(defaults.data(forKey: "summary.v1") == nil)
    let refresh = Store(defaults: nil)
    refresh.add([b])
    refresh.autoRefresh = true
    refresh.launch()
    precondition(refresh.worker != nil)
    try await wait(refresh)
    refresh.launch()
    precondition(refresh.worker == nil)
    let missing = (0..<3416).map { root.appendingPathComponent("missing-\($0)").path }
    let skipped = Worker().scan(missing)!
    precondition(skipped.skipped == 3416 && skipped.issues.count == 100)
    precondition(skipped.reasons["Missing or changed"] == 3416)
    let many = root.appendingPathComponent("many")
    for i in 1...105 {
      let folder = many.appendingPathComponent("group-\(i)")
      try fm.createDirectory(at: folder, withIntermediateDirectories: true)
      try Data(repeating: 0, count: i).write(to: folder.appendingPathComponent("sample.xyz"))
    }
    let ranked = Worker().scan([many.path])!
    precondition(
      ranked.breakdown["Other"]?.count == 100 && ranked.breakdown["Other"]?.first?.size.bytes == 105
    )
    precondition(ranked.categories["Other"]?.files == 105)
    refresh.selected = "Applications"
    refresh.finish(ranked, paths: [many.path])
    precondition(refresh.selected == nil)
    print("B12 rescan navigation, scope locking and selection fallback passed")
    print("B08-B11 startup, bundle breakdown, opt-in summary and skip reasons passed")
    if ProcessInfo.processInfo.environment["DISKARD_WINDOW_QA"] == "1" {
      try await discoveryButtons()
    }
    print("B04 B07 skipped scope, recovery, refresh and stale timestamp passed")
  }
}
