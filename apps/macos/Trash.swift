import SwiftUI

enum Outcome: Equatable {
  case pending
  case moved(URL?)
  case skipped, failed, uncertain

  func description(demo: Bool) -> String {
    if demo && self == .failed {
      return "Simulated failure. Choose Review remaining to retry."
    }
    if demo, case .moved = self { return "Moved to Demo Trash" }
    return label
  }
  var label: String {
    switch self {
    case .pending: "Not started"
    case .moved: "Moved to Trash"
    case .skipped: "Skipped · File, access or eligibility changed"
    case .failed: "Move failed · Check folder access"
    case .uncertain: "Check Trash and rescan before selecting again"
    }
  }
}

struct MoveRecord: Identifiable {
  let item: PlannedItem
  var result = Outcome.pending
  var id: String { item.id }
  func spokenOutcome(demo: Bool) -> String {
    [result.description(demo: demo), size(item.row.bytes), item.row.path].joined(separator: ", ")
  }
  var moved: Bool {
    if case .moved = result { return true }
    return false
  }

  static func execute(_ item: PlannedItem, home: String?, paths: [String]) -> Outcome {
    let row = item.row
    let fm = FileManager.default
    guard paths.contains(where: { $0 == "/" || row.path.hasPrefix($0 + "/") }),
      Planning.allowed(row, home: home, cache: item.cache),
      !fm.isUbiquitousItem(at: row.url),
      let reference = (row.url as NSURL).fileReferenceURL(),
      (reference as NSURL).filePathURL?.path == row.path,
      Planning.allowed(row, home: home, cache: item.cache)
    else { return .skipped }
    if let keep = item.keep {
      guard paths.contains(where: { $0 == "/" || keep.path.hasPrefix($0 + "/") }),
        Discovery.equal(row, keep, home: home),
        Planning.allowed(row, home: home, cache: item.cache),
        (reference as NSURL).filePathURL?.path == row.path
      else { return .skipped }
    }
    var destination: NSURL?
    do {
      try fm.trashItem(at: reference, resultingItemURL: &destination)
      return .moved(destination as URL?)
    } catch {
      return row.access() == .local ? .failed : .uncertain
    }
  }

}

struct Cleanup {
  var records: [MoveRecord] = []
  var running = false
  var stopping = false
  var showing = false
  var measured: Date?
  var available: UInt64?
  var moved: [MoveRecord] { records.filter(\.moved) }
  var bytes: UInt64 { moved.reduce(0) { $0 + $1.item.row.bytes } }
  func recovery(demo: Bool, canRestore: Bool) -> String {
    if demo {
      let summary = "No personal files moved or disk space freed."
      guard canRestore, !moved.isEmpty else { return summary }
      return summary + " Show the sidebar, then choose Demo Mode → Restore sample items."
    }
    guard !moved.isEmpty else {
      return records.contains { $0.result == .uncertain }
        ? "Check Trash and rescan before selecting again." : "No items moved to Trash."
    }
    return "Items in Trash may still use space. Restore in Finder by dragging back to the original folder. Keep both if a name is taken, then rescan."
  }
  var retryable: [MoveRecord] { records.filter { $0.result == .failed || $0.result == .pending } }
}

extension Store {
  private func simulateMove() {
    guard plan.reviewing, plan.checked, canPlan else { return }
    runReviewed { [weak self] item, _, _ in
      try? await Task.sleep(nanoseconds: 450_000_000)
      guard let self else { return .skipped }
      if demo.failNext {
        demo.failNext = false
        return .failed
      }
      guard demo.removed.insert(item.row.path).inserted else { return .skipped }
      return .moved(nil)
    }
  }

  var requiredFolders: [URL] {
    let fresh = locations.filter(\.fresh)
    return Set(
      plan.items.compactMap { item -> URL? in
        if fresh.contains(where: { $0.id == "/" || item.row.path.hasPrefix($0.id + "/") }) {
          return nil
        }
        guard let home = plan.root else { return item.row.url.deletingLastPathComponent() }
        if let project = XcodeEvidence.project(item.row, home: home) { return project }
        if !item.cache { return item.row.url.deletingLastPathComponent() }
        return URL(fileURLWithPath: home, isDirectory: true)
          .appendingPathComponent(
            ".npm/_cacache/content-v2/sha512", isDirectory: true)
      }
    ).sorted { $0.path < $1.path }
  }

  func confirmMove() {
    if isDemo {
      simulateMove()
      return
    }
    guard plan.reviewing, plan.checked, canPlan else { return }
    let reviewed = plan.items.map(\.id)
    var grants: [URL] = []
    for folder in requiredFolders {
      let panel = NSOpenPanel()
      panel.canChooseFiles = false
      panel.canChooseDirectories = true
      panel.directoryURL = folder
      panel.prompt = "Allow reviewed moves"
      panel.message =
        "Saved access is read-only. Choose " + folder.path + " to move the reviewed files to Trash."
      guard panel.runModal() == .OK, let url = panel.url, url.path == folder.path,
        reviewed == plan.items.map(\.id)
      else {
        for grant in grants { grant.stopAccessingSecurityScopedResource() }
        plan.checked = false
        return
      }
      if url.startAccessingSecurityScopedResource() { grants.append(url) }
    }
    runReviewed(grants: grants) { item, home, paths in
      await Task.detached(priority: .userInitiated) {
        MoveRecord.execute(item, home: home, paths: paths)
      }.value
    }
  }

  func runReviewed(
    grants: [URL] = [], move: @escaping @MainActor (PlannedItem, String?, [String]) async -> Outcome
  ) {
    var submitted = false
    defer { if !submitted { for url in grants { url.stopAccessingSecurityScopedResource() } } }

    guard plan.reviewing, plan.checked, canPlan, !cleanup.running,
      !plan.items.isEmpty, plan.invalid.isEmpty, plan.conflictingIDs.isEmpty, snapshot?.paths == scanPaths
    else { return }
    let paths = scanPaths
    let home = plan.root
    let items = plan.items
    guard items.allSatisfy({ candidate($0.row)?.cache == $0.cache }) else {
      plan.invalidate()
      message = "Selection changed. Rescan and review again."
      return
    }
    cleanup = Cleanup(records: items.map { MoveRecord(item: $0) }, running: true, showing: true)
    plan.clear()
    submitted = true
    beginMutation()
    Task {
      for (i, item) in items.enumerated() {
        if cleanup.stopping || paths != scanPaths { break }
        let result = await move(item, home, paths)
        cleanup.records[i].result = result
        await Task.yield()
      }
      for url in grants { url.stopAccessingSecurityScopedResource() }
      cleanup.available = capacityNow?.free
      cleanup.measured = Date()
      cleanup.running = false
      scan(manual: false)
    }
  }

  func retryFailures() {
    guard canPlan, plan.items.isEmpty, !cleanup.running else { return }
    for entry in cleanup.retryable {
      if let item = candidate(entry.item.row), item.cache == entry.item.cache {
        plan.add(entry.item)
      }
    }
    cleanup.showing = false
    if plan.items.isEmpty {
      message = "No remaining files passed checks. Inspect the current scan."
    } else {
      reviewPlan()
    }
  }
}

struct Receipt: View {
  @State private var selectedOutcome: String?
  @ObservedObject var store: Store
  var body: some View {
    let run = store.cleanup
    VStack(alignment: .leading, spacing: DiskStyle.inset) {
      Text(
        store.copyForMode(
          run.running ? "Moving to Trash" : "Cleanup receipt",
          run.running ? "Simulating cleanup" : "Demo receipt")
      ).font(.title.bold())
      Text(
        "\(run.moved.count) of \(run.records.count) moved to \(store.copyForMode("Trash","Demo Trash")) · \(size(run.bytes))"
      ).font(.title3.weight(.medium)).monospacedDigit()
      if let time = run.measured {
        Text(
          (run.available.map { size($0) + " available" } ?? "Available space unknown") + " · "
            + time.formatted())
        Text(
          run.recovery(demo: store.isDemo, canRestore: !store.demo.removed.isEmpty)
        ).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
      }
      // Native list rows keep adjacent static outcomes separate in the accessibility tree.
      List(Array(run.records.enumerated()), id: \.element.id, selection: $selectedOutcome) {
        position, entry in
        VStack(alignment: .leading, spacing: DiskStyle.gap) {
          VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .top) {
              Text(entry.result.description(demo: store.isDemo)).fontWeight(.medium)
              Spacer()
              Text(size(entry.item.row.bytes)).monospacedDigit()
            }
            Text(entry.item.row.path).textSelection(.enabled).font(.callout).fixedSize(
              horizontal: false, vertical: true)
          }.accessibilityElement(children: .ignore).accessibilityLabel(
            entry.spokenOutcome(demo: store.isDemo)
          )
          .accessibilityAddTraits(.isStaticText)
          .accessibilityIdentifier("receipt-outcome-\(position)")
          if case .moved(let url) = entry.result, let url {
            Button("Show in Trash") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
              .accessibilityLabel("Show in Trash: " + entry.item.row.actionName)
          }

        }.tag(entry.id)
      }.listStyle(.plain).accessibilityLabel("Cleanup outcomes")
      if run.running {
        ProgressView(
          value: Double(run.records.filter { $0.result != .pending }.count),
          total: Double(run.records.count))
        Button(run.stopping ? "Stopping…" : "Stop after current file") {
          store.cleanup.stopping = true
        }.keyboardShortcut(.cancelAction).disabled(run.stopping)
      } else {
        HStack {
          if store.worker != nil {
            Text("Refreshing…")
          } else if store.stale {
            Text("Totals out of date").foregroundStyle(.orange)
          }
          Spacer()
          if !run.retryable.isEmpty {
            Button("Review remaining") { store.retryFailures() }.disabled(
              !store.canPlan || !store.plan.items.isEmpty)
          }
          Button("Rescan") { store.scan() }.disabled(store.worker != nil || store.locations.isEmpty)
          Button("Done") { store.cleanup.showing = false }.keyboardShortcut(.cancelAction)
        }
      }
    }.padding(DiskStyle.page).frame(width: 610, height: 450).interactiveDismissDisabled(run.running)
  }
}

struct CleanupSheet: View {
  @ObservedObject var store: Store
  var body: some View {
    if store.cleanup.showing { Receipt(store: store) } else { PlanReview(store: store) }
  }
}
