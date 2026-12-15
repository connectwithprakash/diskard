import SwiftUI

struct GroupSize: Decodable { let files, bytes: UInt64 }
struct Report: Decodable {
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
  private var stopped = false
  private var next = 0.0
  var notify: @Sendable (UInt64) -> Void = { _ in }
  var isStopped: Bool { lock.withLock { stopped } }
  func stop() { lock.withLock { stopped = true } }
  func visit(_ count: UInt64) -> Bool {
    if lock.withLock({ stopped }) { return false }
    let now = ProcessInfo.processInfo.systemUptime
    if now >= next {
      next = now + 0.1
      notify(count)
    }
    return true
  }
  func scan(_ paths: [String]) -> Report? {
    guard let data = try? JSONEncoder().encode(paths) else { return nil }
    let input = String(decoding: data, as: UTF8.self)
    return withExtendedLifetime(self) {
      guard
        let raw = diskard_scan(
          input, Unmanaged.passUnretained(self).toOpaque(),
          { ptr, count in
            Unmanaged<Worker>.fromOpaque(ptr!).takeUnretainedValue().visit(count)
          })
      else { return nil }
      defer { diskard_free(raw) }
      return try? JSONDecoder().decode(Report.self, from: Data(bytes: raw, count: strlen(raw)))
    }
  }
}
struct Location: Identifiable {
  let url: URL
  let scoped: Bool
  var id: String { url.path }
}

@MainActor final class Store: ObservableObject {
  @Published var locations: [Location] = []
  @Published var expired: [String] = []
  @Published var snapshot: Snapshot?
  @Published var worker: Worker?
  @Published var visited: UInt64 = 0
  @Published var message = ""
  @Published var started = false
  @Published var stale = false
  @Published var selected: String?
  private let defaults: UserDefaults?
  private var saved: [String: Data] = [:]
  init(defaults: UserDefaults? = .standard) {
    self.defaults = defaults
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
  var hasStartup: Bool { locations.contains { $0.id == "/" } }
  // A readable child can sit below a parent the sandbox cannot enumerate.
  // Rust de-duplicates overlapping roots by device and inode.
  var scanPaths: [String] {
    (hasStartup ? ["/"] : []) + locations.map(\.id).filter { $0 != "/" }
  }
  var volumeSummary: String? {
    guard let info = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
      let total = info[.systemSize] as? NSNumber, let free = info[.systemFreeSize] as? NSNumber,
      total.uint64Value >= free.uint64Value
    else { return nil }
    return
      "\(size(free.uint64Value)) available · \(size(total.uint64Value - free.uint64Value)) used of \(size(total.uint64Value))"
  }

  @discardableResult
  func choose(replacing: String? = nil, startup: Bool = false) -> Bool {
    guard worker == nil else { return false }
    let volume = startup || replacing == "/"
    let panel = NSOpenPanel()
    panel.canChooseDirectories = true
    panel.canChooseFiles = false
    panel.allowsMultipleSelection = replacing == nil && !volume
    if volume { panel.directoryURL = URL(fileURLWithPath: "/") }
    panel.prompt = "Allow read access"
    panel.message =
      volume
      ? "Select the startup disk to inspect accessible file names and sizes. Diskard remembers this read-only grant until you remove it. Protected locations may be skipped."
      : "Diskard reads names and sizes in the folders you choose. It cannot delete files."
    started = true
    guard panel.runModal() == .OK else { return false }
    return accept(panel.urls, replacing: replacing, startup: volume)
  }
  func scanMac() {
    if choose(startup: true) && hasStartup { scan() }
  }
  func accept(_ urls: [URL], replacing: String?, startup: Bool) -> Bool {
    guard !urls.isEmpty, worker == nil else { return false }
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
    guard worker == nil else { return }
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
      locations.append(Location(url: url, scoped: access))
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
    guard worker == nil else { return }
    invalidate()
    if let loc = locations.first(where: { $0.id == path }), loc.scoped {
      loc.url.stopAccessingSecurityScopedResource()
    }
    locations.removeAll { $0.id == path }
    expired.removeAll { $0 == path }
    saved.removeValue(forKey: path)
    defaults?.set(saved, forKey: "folders")
  }
  private func invalidate() {
    stale = false
    snapshot = nil
    selected = nil
    message = ""
  }
  func scan() {
    guard worker == nil, !locations.isEmpty else { return }
    let task = Worker()
    let paths = scanPaths
    worker = task
    visited = 0
    message = ""
    selected = nil

    task.notify = { [weak self, weak task] n in
      DispatchQueue.main.async { [weak self, weak task] in
        if let task, self?.worker === task { self?.visited = n }
      }
    }
    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      let result = task.scan(paths)
      DispatchQueue.main.async { [weak self] in
        guard let self, self.worker === task else { return }
        self.finish(result, paths: paths)
      }
    }
  }
  func stop() {
    worker?.stop()
    message = "Stopping…"
  }
  func finish(_ report: Report?, paths: [String]) {
    let stopped = worker?.isStopped == true
    worker = nil
    stale = snapshot != nil
    if report?.cancelled == true || stopped {
      if snapshot == nil, let report, report.cancelled, report.files > 0 {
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
      report.skipped += expired.count
      report.issues = Array(
        (expired.map { "\($0) · Access expired. Reconnect in Scan locations." } + report.issues)
          .prefix(100))
    }
    stale = false
    snapshot = Snapshot(report: report, date: Date(), paths: paths)
    if report.usersSkipped {
      message =
        "Partial scan. Diskard couldn’t list Users. Use Add folders for specific folders, then rescan. Skipped sizes are unknown."
    } else if !report.complete {
      message =
        "Partial scan. Size is unknown for \(report.skipped) skipped \(report.skipped == 1 ? "location" : "locations")."
    }
  }
}
