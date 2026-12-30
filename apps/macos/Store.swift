import SwiftUI

struct GroupSize: Codable { let files, bytes: UInt64 }
struct Contribution: Codable {
  let path: String
  let size: GroupSize
}
struct LastSummary: Codable {
  let date: Date
  let report: Report
  var classifier: Int? = 2
}
struct Report: Codable {
  var artifacts: [ArtifactGroup]?
  var suggestions: [ItemRow]?
  var breakdown: [String: [Contribution]]
  var reasons: [String: Int]
  let files, bytes, links: UInt64
  let usersSkipped: Bool
  var skipped, volumes: Int
  let categories: [String: GroupSize]
  var issues: [String]
  var cancelled, complete: Bool
  let capacity, available: UInt64?
}
struct Snapshot {
  let report: Report
  let date: Date
  let paths: [String]
}
final class Worker: @unchecked Sendable {
  private let lock = NSLock()
  private(set) var index: ScanIndex?
  private var stopped = false
  private var next = 0.0
  var notify: @Sendable (UInt64) -> Void = { _ in }
  var isStopped: Bool { lock.withLock { stopped } }
  func stop() { lock.withLock { stopped = true } }
  func visit(_ count: UInt64) -> Bool {
    if lock.withLock({ stopped }) { return false }
    // Poll cancellation on every entry. Only sample the progress clock in batches.
    guard count == 1 || count.isMultiple(of: 32) else { return true }
    let now = ProcessInfo.processInfo.systemUptime
    if now >= next {
      next = now + 0.1
      notify(count)
    }
    return true
  }
  func sample(_ data: Data) -> Report? {
    var pointer: UnsafeMutableRawPointer?
    guard let raw = diskard_demo(String(decoding: data, as: UTF8.self), &pointer) else {
      return nil
    }
    defer { diskard_free(raw) }
    index = pointer.map(ScanIndex.init)
    return try? JSONDecoder().decode(Report.self, from: Data(bytes: raw, count: strlen(raw)))
  }
  struct Request: Encodable {
    let roots: [String]
    let home: String?
    let uid = getuid()
    let now = Int64(Date().timeIntervalSince1970)
  }
  func scan(_ paths: [String], home: String? = Planning.home) -> Report? {
    guard let data = try? JSONEncoder().encode(Request(roots: paths, home: home)) else {
      return nil
    }
    let input = String(decoding: data, as: UTF8.self)
    var pointer: UnsafeMutableRawPointer?
    return withExtendedLifetime(self) {
      guard
        let raw = diskard_scan(
          input, &pointer, Unmanaged.passUnretained(self).toOpaque(),
          { ptr, count in
            Unmanaged<Worker>.fromOpaque(ptr!).takeUnretainedValue().visit(count)
          })
      else { return nil }
      index = pointer.map(ScanIndex.init)
      defer { diskard_free(raw) }
      var report = try? JSONDecoder().decode(
        Report.self, from: Data(bytes: raw, count: strlen(raw)))
      let verified = report?.suggestions?.filter { Planning.allowed($0, home: home, cache: true) }
      report?.suggestions = verified
      return report
    }
  }

}
struct Location: Identifiable {
  let url: URL
  let scoped: Bool
  var fresh = false
  var id: String { url.path }
}

// The sidebar and results should not recalculate disk capacity on each progress tick.
@MainActor final class ScanProgress: ObservableObject {
  @Published var visited: UInt64 = 0
}

@MainActor final class Store: ObservableObject {
  @Published var locations: [Location] = []
  @Published var expired: [String] = []
  @Published var cleanup = Cleanup()
  func beginMutation() {
    stale = true
    defaults?.removeObject(forKey: isDemo ? "sample.summary.v1" : "summary.v1")
    defaults?.set(true, forKey: isDemo ? "sample.needsReconciliation" : "needsReconciliation")
  }
  @Published var toolsOpen = false
  @Published var interval = 0 {
    didSet {
      guard !isDemo else { return }
      defaults?.set(interval, forKey: "schedule.days")
      nextScan = interval == 0 ? nil : Date().addingTimeInterval(Double(interval) * 86400)
    }
  }
  @Published var nextScan: Date? {
    didSet { if !isDemo { defaults?.set(nextScan, forKey: "schedule.next") } }
  }
  func tick(_ now: Date) {
    guard !isDemo, interval > 0, let due = nextScan, now >= due, !locations.isEmpty,
      expired.isEmpty, worker == nil, !toolsOpen, !plan.reviewing, !plan.showingExcluded,
      !reviewing,
      !cleanup.running, !cleanup.showing, plan.items.isEmpty, selected == nil
    else { return }
    nextScan = now.addingTimeInterval(Double(interval) * 86400)
    scan(manual: false)
  }
  @Published var plan: Planning
  private(set) var index: ScanIndex? {
    didSet { if index !== oldValue { plan.forgetMatches() } }
  }
  private var investigations: [ArtifactPage: ArtifactSelection] = [:]
  func investigation(_ page: ArtifactPage) -> ArtifactSelection {
    if let existing = investigations[page] { return existing }
    let selection = ArtifactSelection()
    investigations[page] = selection
    return selection
  }
  private var sessions: [String: Investigation] = [:]
  func session(for category: String, group: String? = nil) -> Investigation {
    let key = category + (group.map { "\u{0}" + $0 } ?? "")
    if let current = sessions[key] { return current }
    let current = Investigation(category, isDemo: isDemo)
    if category != "Applications" { current.query.expanded = Set(snapshot?.paths ?? []) }
    if let group {
      current.query.group = group
      current.query.expanded.insert(group)
    }
    sessions[key] = current
    return current
  }
  @Published var snapshot: Snapshot?
  @Published var worker: Worker?
  let progress = ScanProgress()
  var visited: UInt64 { progress.visited }
  @Published var message = ""
  @Published var started = false
  @Published var stale = false
  weak var reviewOrigin: NSButton?
  func restoreReviewFocus() {
    defer { reviewOrigin = nil }
    guard let origin = reviewOrigin, origin.isEnabled, !plan.items.isEmpty else { return }
    DispatchQueue.main.async { [weak origin] in
      guard let origin, let window = origin.window, window.attachedSheet == nil,
        !origin.isHiddenOrHasHiddenAncestor
      else { return }
      window.makeFirstResponder(origin)
    }
  }
  @Published var reviewing = false
  func openCategory(_ name: String, window: NSWindow?) {
    if let window, let model = sessions[name], let field = model.lastControl,
      field == "search" || field == "extension"
    {
      SearchHandoff().begin(window, store: self, model: model, field: field)
    }
    selected = name
  }
  @Published var selected: String?
  @Published var remember = false {
    didSet {
      defaults?.set(remember, forKey: isDemo ? "sample.rememberSummary" : "rememberSummary")
      if remember {
        saveSummary()
      } else {
        defaults?.removeObject(forKey: isDemo ? "sample.summary.v1" : "summary.v1")
        if restored {
          snapshot = nil
          restored = false
          stale = false
          selected = nil
          message = ""
        }
      }
    }
  }
  @Published var autoRefresh = false {
    didSet {
      defaults?.set(autoRefresh, forKey: isDemo ? "sample.refreshOnLaunch" : "refreshOnLaunch")
    }
  }
  @Published var restored = false
  private var launched = false
  @Published var appearance: Appearance {
    didSet {
      defaults?.set(appearance.rawValue, forKey: isDemo ? "sample.appearance" : "appearance")
    }
  }
  @Published var history: ScanHistory {
    didSet {
      if oldValue.enabled != history.enabled {
        defaults?.set(
          history.enabled, forKey: isDemo ? "sample.history.enabled" : "history.enabled")
      }
    }
  }
  private var grantEpoch: String
  var historyScope: ScanScope? {
    guard expired.isEmpty else { return nil }
    if isDemo {
      return scanPaths.isEmpty
        ? nil : ScanScope(volume: "Demo", roots: scanPaths.joined() + grantEpoch, classifier: 1)
    }
    return ScanScope.identify(scanPaths, generation: grantEpoch)
  }
  private(set) var liveScope: ScanScope?
  private let defaults: UserDefaults?
  private var saved: [String: Data] = [:]
  let isDemo: Bool
  init(
    defaults: UserDefaults? = .standard, home: @autoclosure () -> String? = Planning.home,
    historyFile: URL? = nil, isDemo: Bool = false
  ) {
    self.isDemo = isDemo
    if !isDemo, let days = defaults?.integer(forKey: "schedule.days"), [1, 7].contains(days) {
      interval = days
      nextScan =
        defaults?.object(forKey: "schedule.next") as? Date
        ?? Date().addingTimeInterval(Double(days) * 86400)
    }
    appearance =
      Appearance(
        rawValue: defaults?.string(forKey: isDemo ? "sample.appearance" : "appearance") ?? "")
      ?? .system
    grantEpoch = defaults?.string(forKey: isDemo ? "sample.grantEpoch" : "grantEpoch") ?? ""
    let file =
      historyFile
      ?? (defaults === UserDefaults.standard
        ? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
          .appendingPathComponent(
            isDemo ? "Diskard/demo-history-v1.json" : "Diskard/history-v1.json") : nil)
    history = ScanHistory(
      file: file,
      enabled: defaults?.bool(forKey: isDemo ? "sample.history.enabled" : "history.enabled")
        ?? false)
    plan = Planning(home: isDemo ? DemoLibrary.mac : home(), defaults: defaults, isDemo: isDemo)
    self.defaults = defaults
    if isDemo {
      demo = DemoLibrary(defaults: defaults)
      if let scope = defaults?.string(forKey: "demoScope"), DemoLibrary.scopes.contains(scope) {
        locations = [
          Location(url: URL(fileURLWithPath: scope, isDirectory: true), scoped: false, fresh: true)
        ]
        saved[scope] = Data()
        started = true
      }
    } else {
      saved = defaults?.dictionary(forKey: "folders") as? [String: Data] ?? [:]
      for (path, bookmark) in saved.sorted(by: { $0.key < $1.key }) {
        var stale = false
        guard
          let url = try? URL(
            resolvingBookmarkData: bookmark, options: [.withSecurityScope, .withoutUI],
            relativeTo: nil, bookmarkDataIsStale: &stale), !stale, url.path == path,
          url.startAccessingSecurityScopedResource()
        else {
          expired.append(path)
          continue
        }
        locations.append(Location(url: url, scoped: true))
      }
      started = !saved.isEmpty

    }
    remember =
      defaults?.bool(forKey: isDemo ? "sample.rememberSummary" : "rememberSummary") ?? false
    autoRefresh =
      defaults?.bool(forKey: isDemo ? "sample.refreshOnLaunch" : "refreshOnLaunch") ?? false
    if started, remember,
      let data = defaults?.data(forKey: isDemo ? "sample.summary.v1" : "summary.v1"),
      let previous = try? JSONDecoder().decode(LastSummary.self, from: data),
      previous.classifier == 2
    {
      snapshot = Snapshot(report: previous.report, date: previous.date, paths: scanPaths)
      restored = true
      stale = !expired.isEmpty || Date().timeIntervalSince(previous.date) >= 86400
      if !expired.isEmpty { message = "Access expired. Reconnect to refresh the saved summary." }
    }
  }
  func launch() {
    guard !launched else { return }
    launched = true
    if defaults?.bool(forKey: isDemo ? "sample.needsReconciliation" : "needsReconciliation") == true
    {
      message = "Cleanup may have been interrupted. Check Trash and rescan. No moves will resume."
      return
    }
    if autoRefresh && (snapshot == nil || stale) && expired.isEmpty { scan(manual: false) }
  }
  private func saveSummary() {
    guard !stale, !cleanup.running, remember, !restored, let snap = snapshot,
      !snap.report.cancelled,
      snap.paths.allSatisfy({ saved[$0] != nil })
    else { return }
    var summary = snap.report
    summary.artifacts = nil
    summary.suggestions = nil
    summary.breakdown = [:]
    summary.issues = []
    defaults?.set(
      try? JSONEncoder().encode(LastSummary(date: snap.date, report: summary)),
      forKey: isDemo ? "sample.summary.v1" : "summary.v1"
    )
  }
  private static let liveDiskName =
    (try? URL(fileURLWithPath: "/").resourceValues(forKeys: [.volumeNameKey]).volumeName)
    ?? "Startup disk"
  var diskName: String { isDemo ? "Sample Mac" : Self.liveDiskName }

  var scopeLabel: String {
    if hasStartup {
      return locations.count == 1 ? diskName : "\(diskName) + \(locations.count-1) extra"
    }
    if locations.count == 1 { return locations[0].url.lastPathComponent }
    return locations.isEmpty ? "No locations" : "\(locations.count) folders"
  }
  var hasStartup: Bool { locations.contains { $0.id == "/" } }
  // A readable child can sit below a parent the sandbox cannot enumerate.
  // Rust de-duplicates overlapping roots by device and inode.
  var scanPaths: [String] {
    (hasStartup ? ["/"] : []) + locations.map(\.id).filter { $0 != "/" }
  }
  var capacityNow: (total: UInt64, free: UInt64)? {
    if isDemo {
      return (100_000_000_000, 40_000_000_000)
    }
    guard let info = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
      let total = info[.systemSize] as? NSNumber, let free = info[.systemFreeSize] as? NSNumber,
      total.uint64Value >= free.uint64Value
    else { return nil }
    return (total.uint64Value, free.uint64Value)

  }
  var volumeSummary: String? {
    guard let v = capacityNow else { return nil }
    return "\(size(v.free)) available · \(size(v.total - v.free)) used of \(size(v.total))"
  }

  @Published var demo = DemoLibrary()
  func useSample(_ scope: String, partial: Bool = false) {
    guard isDemo, worker == nil, !cleanup.running, !plan.reviewing, !cleanup.showing,
      DemoLibrary.scopes.contains(scope)
    else { return }
    if scanPaths != [scope] { invalidate() }
    demo.partial = partial
    saved = [scope: Data()]
    locations = [
      Location(url: URL(fileURLWithPath: scope, isDirectory: true), scoped: false, fresh: true)
    ]
    defaults?.set(scope, forKey: "demoScope")
    started = true
    scan()
  }
  func resetDemo() {
    guard isDemo, worker == nil, !cleanup.running, !cleanup.showing, !plan.reviewing else { return }
    remove("")
    demo = DemoLibrary(defaults: defaults, reset: true)
    cleanup = Cleanup()
    defaults?.removeObject(forKey: "sample.needsReconciliation")
    history.erase()
    history.enabled = false
    history.days = 30
    plan.restoreSuggestions()
    remember = false
    autoRefresh = false
    appearance = .system
    started = false
  }
  func restoreDemo() {
    guard isDemo, worker == nil, !cleanup.running else { return }
    demo.removed = []
    cleanup = Cleanup()
    invalidate()
    if locations.isEmpty { scanMac() } else { scan(manual: false) }
  }

  @discardableResult
  func choose(replacing: String? = nil, startup: Bool = false) -> Bool {
    guard !cleanup.running, worker == nil else { return false }
    if isDemo {
      useSample(startup ? DemoLibrary.mac : DemoLibrary.downloads)
      return true
    }
    let volume = startup || replacing == "/"
    let panel = NSOpenPanel()
    panel.canChooseDirectories = true
    panel.canChooseFiles = false
    panel.allowsMultipleSelection = replacing == nil && !volume
    if volume { panel.directoryURL = URL(fileURLWithPath: "/") }
    panel.prompt = "Allow access"
    panel.message =
      volume
      ? "Select the startup disk to inspect accessible file names and sizes. This session allows reviewed moves to Trash. Saved access is read-only. Protected locations may be skipped."
      : "Diskard reads names and sizes in the folders you choose. Only confirmed files can move to Trash. Saved access is read-only."
    started = true
    guard panel.runModal() == .OK else { return false }
    let accepted = accept(panel.urls, replacing: replacing, startup: volume)
    if accepted && !volume && replacing == nil { scan() }
    return accepted
  }
  func scanMac() {
    if isDemo {
      useSample(DemoLibrary.mac)
      return
    }
    if choose(startup: true) && hasStartup { scan() }
  }
  func accept(_ urls: [URL], replacing: String?, startup: Bool) -> Bool {
    guard !isDemo, !urls.isEmpty, worker == nil else { return false }
    if startup && urls.map(\.path) != ["/"] {
      message = "Select the startup disk itself, or use Add folders for a smaller scan."
      return false
    }
    if !startup && urls.contains(where: { $0.path == "/" }) {
      message = "Use Scan my Mac to inspect the startup disk."
      return false
    }
    if let replacing, urls.first?.path != replacing {
      message = "Choose the original folder to reconnect it."
      return false
    }
    add(urls)
    if let replacing, !expired.contains(replacing) { scan() }
    return urls.allSatisfy { url in locations.contains { $0.id == url.path } }
  }
  func add(_ urls: [URL]) {
    guard !cleanup.running, worker == nil else { return }
    guard !isDemo else { return }
    started = true
    for url in urls where !locations.contains(where: { $0.id == url.path }) {
      guard (try? url.resourceValues(forKeys: [.volumeIsLocalKey]).volumeIsLocal) == true,
        let device = deviceID(url),
        device == deviceID(FileManager.default.homeDirectoryForCurrentUser)
      else {
        message = "Choose a readable folder on the startup data volume."
        continue
      }
      invalidate()
      let access = url.startAccessingSecurityScopedResource()
      locations.append(Location(url: url, scoped: access, fresh: true))
      expired.removeAll { $0 == url.path }
      saved[url.path] = try? url.bookmarkData(
        options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
        includingResourceValuesForKeys: nil, relativeTo: nil)
      defaults?.set(saved, forKey: "folders")
    }
  }
  private func deviceID(_ url: URL) -> NSNumber? {
    (try? FileManager.default.attributesOfItem(atPath: url.path)[.systemNumber]) as? NSNumber
  }
  func temporary(_ path: String) -> Bool { saved[path] == nil }
  func remove(_ path: String) {
    guard !cleanup.running, worker == nil else { return }
    invalidate()
    grantEpoch = UUID().uuidString
    defaults?.set(grantEpoch, forKey: isDemo ? "sample.grantEpoch" : "grantEpoch")
    if isDemo {
      locations = []
      saved = [:]
      defaults?.removeObject(forKey: "demoScope")
      return
    }
    if let loc = locations.first(where: { $0.id == path }), loc.scoped {
      loc.url.stopAccessingSecurityScopedResource()
    }
    locations.removeAll { $0.id == path }
    expired.removeAll { $0 == path }
    saved.removeValue(forKey: path)
    defaults?.set(saved, forKey: "folders")
  }

  private func invalidate() {
    liveScope = nil
    plan.clear()
    for session in sessions.values { session.cancel() }
    sessions.removeAll()
    investigations.removeAll()
    index = nil
    defaults?.removeObject(forKey: isDemo ? "sample.summary.v1" : "summary.v1")
    restored = false
    stale = false
    snapshot = nil
    selected = nil
    message = ""
  }
  func scan(manual: Bool = true) {
    guard !cleanup.running, worker == nil, !locations.isEmpty else { return }
    let task = Worker()
    plan.invalidate()
    let home = plan.root
    let paths = scanPaths
    let generation = grantEpoch
    let checkScope = !isDemo && expired.isEmpty && (history.enabled || !history.points.isEmpty)

    let token = manual && history.enabled ? history.epoch : nil
    reviewing = false
    worker = task
    progress.visited = 0
    message = ""

    task.notify = { [weak self, weak task] n in
      DispatchQueue.main.async { [weak self, weak task] in
        if let task, self?.worker === task { self?.progress.visited = n }
      }
    }
    if isDemo {
      let scope = historyScope
      let data = try? JSONEncoder().encode(demo.request(paths[0]))
      Task {
        for step in 1...32 {
          try? await Task.sleep(nanoseconds: 80_000_000)
          guard self.worker === task else { return }
          if task.isStopped {
            finish(nil, paths: paths)
            return
          }
          progress.visited = UInt64(step)
        }
        let result = data.flatMap(task.sample)
        finish(result, paths: paths, index: task.index)
        guard !stale, let result, result.complete, let scope, let snapshot else { return }
        liveScope = scope
        if let token { history.record(result, scope: scope, date: snapshot.date, token: token) }
      }
      return
    }
    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      let scope = checkScope ? ScanScope.identify(paths, generation: generation) : nil
      let result = task.scan(paths, home: home)
      let stable =
        scope != nil && !task.isStopped && result?.complete == true
        && scope == ScanScope.identify(paths, generation: generation)
      DispatchQueue.main.async { [weak self] in
        guard let self, self.worker === task else { return }
        self.finish(result, paths: paths, index: task.index)
        guard stable, !self.stale, !task.isStopped, let scope, self.expired.isEmpty,
          self.scanPaths == paths, generation == self.grantEpoch, let snapshot = self.snapshot
        else { return }
        self.liveScope = scope
        if let token {
          self.history.record(snapshot.report, scope: scope, date: snapshot.date, token: token)
        }
      }
    }

  }
  func stop() {
    worker?.stop()
    message = "Stopping…"
  }
  func finish(_ report: Report?, paths: [String], index: ScanIndex? = nil) {
    liveScope = nil
    let stopped = worker?.isStopped == true
    worker = nil
    stale = snapshot != nil
    if report?.cancelled == true || stopped {
      if snapshot == nil, let report, report.cancelled, report.files > 0 {
        self.index = index
        snapshot = Snapshot(report: report, date: Date(), paths: paths)
      }
      message =
        "Scan stopped. Results are incomplete." + (stale ? " Previous scan shown." : "")
      return
    }
    guard var report else {
      message = "Scan failed. Try again."
      return
    }
    if !report.complete && report.files == 0 && snapshot != nil {
      message =
        "Refresh failed. Showing previous results. "
        + (report.issues.first ?? "Check folder access.")
      return
    }
    if !expired.isEmpty {
      report.complete = false
      report.reasons["Expired grants", default: 0] += expired.count
      report.skipped += expired.count
      report.issues = Array(
        (expired.map { "\($0) · Access expired. Reconnect in Settings > Storage Access." }
          + report.issues)
          .prefix(100))
    }
    stale = false
    restored = false
    self.index = index
    if let selected, selected != "History", ArtifactPage(rawValue: selected) == nil,
      report.categories[selected] == nil
    {
      self.selected = nil
    }
    snapshot = Snapshot(report: report, date: Date(), paths: paths)
    defaults?.removeObject(forKey: isDemo ? "sample.needsReconciliation" : "needsReconciliation")
    saveSummary()
    message =
      report.usersSkipped
      ? "Users couldn’t be listed. Use Add folders to include specific locations." : ""
  }
}
