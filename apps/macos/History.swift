import Charts
import CryptoKit
import SwiftUI

enum Appearance: String, CaseIterable {
  case system = "System"
  case light = "Light"
  case dark = "Dark"
  var scheme: ColorScheme? {
    switch self {
    case .system: nil
    case .light: .light
    case .dark: .dark
    }
  }
}

// Deliberately independent of Report, which also contains paths and item identities.
struct ScanScope: Codable, Equatable {
  let volume, roots: String
  let classifier: Int
  static func identify(_ paths: [String], generation: String) -> Self? {
    guard !paths.isEmpty else { return nil }
    var volumes = Set<String>()
    var hash = SHA256()
    hash.update(data: Data(generation.utf8))
    for path in paths.sorted() {
      var info = stat()
      let url = URL(fileURLWithPath: path, isDirectory: true)
      guard lstat(path, &info) == 0, info.st_mode & S_IFMT == S_IFDIR,
        let uuid = try? url.resourceValues(forKeys: [.volumeUUIDStringKey]).volumeUUIDString
      else { return nil }
      volumes.insert(uuid)
      hash.update(data: Data("\u{0}\(uuid)\u{0}\(info.st_ino)\u{0}\(path)".utf8))
    }
    let volume = Data(SHA256.hash(data: Data(volumes.sorted().joined(separator: "|").utf8)))
      .base64EncodedString()
    return Self(volume: volume, roots: Data(hash.finalize()).base64EncodedString(), classifier: 1)
  }
  func mismatch(_ old: Self) -> String? {
    if volume != old.volume { return "The storage volume changed." }
    if roots != old.roots { return "Scan locations or permissions changed." }
    if classifier != old.classifier { return "Category definitions changed." }
    return nil
  }
}

struct Observation: Codable, Identifiable {
  let id: UUID
  let date: Date
  let scope: ScanScope
  let bytes: [String: UInt64]
  var total: UInt64 { bytes.values.reduce(0, +) }
  func changes(from old: Self) -> [Change] {
    guard date > old.date, scope == old.scope else { return [] }
    return Set(bytes.keys).union(old.bytes.keys).map {
      Change(id: $0, before: old.bytes[$0, default: 0], after: bytes[$0, default: 0])
    }.sorted {
      $0.delta == $1.delta ? $0.id < $1.id : $0.delta > $1.delta
    }
  }
}

struct Change: Identifiable {
  let id: String
  let before, after: UInt64
  var endpoints: String {
    if before != after && size(before) == size(after) {
      return "\(before.formatted()) → \(after.formatted()) bytes"
    }
    return size(before) + " → " + size(after)
  }
  var delta: Int64 { Int64(clamping: after) - Int64(clamping: before) }
  var label: String { delta == 0 ? "No change" : (delta > 0 ? "+" : "−") + size(delta.magnitude) }
}

struct ScanHistory {
  static let lifetime: TimeInterval = 90 * 86400
  let file: URL?
  private(set) var denseSeconds = Set<Double>()
  private(set) var points: [Observation] = [] {
    didSet {
      var seen = Set<Double>()
      denseSeconds.removeAll()
      for point in points {
        let second = floor(point.date.timeIntervalSinceReferenceDate)
        if !seen.insert(second).inserted { denseSeconds.insert(second) }
      }
    }
  }
  private(set) var failure: String?
  private(set) var epoch = UUID()
  var confirming = false
  var days = 30
  var startID: UUID?
  var endID: UUID?
  var enabled: Bool { didSet { epoch = UUID() } }
  init(file: URL?, enabled: Bool, now: Date = Date()) {
    self.file = file
    self.enabled = enabled
    guard let file else { return }
    do {
      let data = try Data(contentsOf: file)
      let decoded = try JSONDecoder().decode([Observation].self, from: data)
      guard
        decoded.allSatisfy({ entry in
          var sum: UInt64 = 0
          for n in entry.bytes.values {
            let (next, overflow) = sum.addingReportingOverflow(n)
            if overflow { return false }
            sum = next
          }
          return true
        }), Set(decoded.map(\.id)).count == decoded.count
      else { throw CocoaError(.fileReadCorruptFile) }
      self.replaceLoaded(decoded.sorted { $0.date < $1.date })
      prune(now)
    } catch CocoaError.fileReadNoSuchFile {} catch {
      failure = "History couldn’t be read. Reopen Diskard to retry or erase history."
    }
  }
  private mutating func replaceLoaded(_ records: [Observation]) { points = records }
  func window(scope: ScanScope, now: Date) -> [Observation] {
    let earliest = now.addingTimeInterval(-Double(days) * 86400)
    return points.filter { $0.scope == scope && $0.date >= earliest && $0.date <= now }
  }
  private mutating func save(_ next: [Observation]) {
    guard let file else {
      failure = "Local history storage is unavailable."
      return
    }
    do {
      try FileManager.default.createDirectory(
        at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      try JSONEncoder().encode(next).write(to: file, options: .atomic)
      points = next
      failure = nil
    } catch { failure = "History couldn’t be saved. Check available storage and reopen Diskard." }
  }
  mutating func prune(_ now: Date) {
    let recent = points.filter { now.timeIntervalSince($0.date) <= Self.lifetime }
    if recent.count != points.count {
      points = recent
      save(recent)
    }
  }
  mutating func record(_ report: Report, scope: ScanScope, date: Date, token: UUID) {
    guard enabled, token == epoch, failure == nil, report.complete, !report.cancelled,
      report.skipped == 0
    else { return }
    let point = Observation(
      id: UUID(), date: date, scope: scope, bytes: report.categories.mapValues(\.bytes))
    save(points.filter { date.timeIntervalSince($0.date) <= Self.lifetime } + [point])
    startID = nil
    endID = nil
  }
  mutating func erase() {
    epoch = UUID()
    confirming = false
    // Only unlink the dedicated file. Never remove a directory or follow a link.
    guard let file, unlink(file.path) == 0 || errno == ENOENT else {
      failure = "History couldn’t be erased. Check access and try again."
      return
    }
    points = []
    failure = nil
    startID = nil
    endID = nil
  }
}

struct HistoryView: View {
  @State private var cursor: UUID?
  static func nearest(_ date: Date, in points: [Observation]) -> Observation? {
    points.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
  }
  @ObservedObject var store: Store
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        Toggle("Keep scan history", isOn: $store.history.enabled).toggleStyle(.switch)
        Text(
          store.history.enabled
            ? "Complete manual scans save category totals locally for 90 days."
            : "Recording is off. Saved totals expire after 90 days. Manage or erase them in Settings."
        ).foregroundStyle(.secondary)
        if let error = store.history.failure { Text(error).foregroundStyle(.orange) }
        if store.worker != nil {
          Text("Waiting for scan results…")
        } else if let scope = store.historyScope {
          if store.snapshot?.report.complete == false || store.stale {
            Text(
              "Only saved complete scans are compared. Rescan to restore current file inspection."
            ).foregroundStyle(.orange)
          }
          comparisons(scope)
        } else {
          Text("Choose accessible scan locations to establish a baseline.")
          SettingsLink { Text("Review locations") }
        }
      }.frame(maxWidth: .infinity, alignment: .leading).padding(4)
    }
  }
  @ViewBuilder func comparisons(_ scope: ScanScope) -> some View {
    let points = store.history.window(scope: scope, now: Date())
    Text(store.scopeLabel).font(.headline)
    Picker("Period", selection: $store.history.days) {
      ForEach([7, 30, 90], id: \.self) { Text("\($0) days").tag($0) }
    }.pickerStyle(.segmented).onChange(of: store.history.days) {
      cursor = nil
      store.history.startID = nil
      store.history.endID = nil
    }
    if let first = points.first, let last = points.last {
      let start = points.first { $0.id == store.history.startID && $0.date < last.date } ?? first
      let end = points.first { $0.id == store.history.endID && $0.date > start.date } ?? last
      let change = Change(id: "Scanned", before: start.total, after: end.total)
      HStack {
        metric("Scanned at end", size(end.total))
        if first.date < last.date { metric("Selected change", change.label) }
        metric("Saved scans", points.count.formatted())
      }.diskPanel()
      if first.date < last.date {
        trend(points, start: start, end: end)
        dates("From", start, points.filter { $0.date < last.date }, true)
        dates("To", end, points.filter { $0.date > start.date }, false)
        if start.total != end.total && size(start.total) == size(end.total) {
          let total = Change(id: "Total", before: start.total, after: end.total)
          Text("Total · " + total.endpoints).monospacedDigit()
        }
        let changes = end.changes(from: start)
        let live =
          store.canPlan && !store.stale && store.liveScope == scope
          && store.snapshot?.report.complete == true && store.index != nil
        if let top = changes.first, top.delta > 0 {
          HStack {
            Text("Largest increase · \(top.id) \(top.label)").font(.headline)
            Spacer()
            if live && (store.snapshot?.report.categories[top.id]?.files ?? 0) > 0 {
              Button("Inspect current " + top.id) { store.selected = top.id }
            }
          }
        } else {
          Text("No category grew.")
        }
        if !live {
          Text("Run a complete scan to inspect current files.").foregroundStyle(.secondary)
        }
        ForEach(changes) { change in
          let present = store.snapshot?.report.categories[change.id]?.files ?? 0 > 0
          Divider()
          HStack {
            VStack(alignment: .leading) {
              Text(change.id).bold()
              Text(change.endpoints).monospacedDigit().foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
              Text(change.label).monospacedDigit()
              ShareBar(
                bytes: change.delta.magnitude, total: changes.map { $0.delta.magnitude }.max() ?? 0,
                tint: change.delta < 0 ? .secondary : .accentColor
              ).frame(width: 86)
            }
            if live {
              if present {
                Button("Inspect") { store.selected = change.id }.accessibilityLabel(
                  "Inspect \(change.id)")
              } else {
                Text("No current items").foregroundStyle(.secondary)
              }
            }
          }
        }
      } else {
        Text("Baseline · \(stamp(first)) · \(size(first.total))").bold()
        Text("Save another complete scan of the same locations to see changes.")
      }
    } else {
      if let previous = store.history.points.last, let reason = scope.mismatch(previous.scope) {
        Text(reason).bold()
      }
      if store.history.enabled && !store.locations.isEmpty { Button("Scan now") { store.scan() } }
      Text(
        "No matching scans in this period. With history on, start a manual scan to set a new baseline."
      )
    }
  }
  func metric(_ label: String, _ amount: String) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(label).font(.callout).foregroundStyle(.secondary)
      Text(amount).font(.title2.weight(.semibold)).monospacedDigit()
    }.frame(maxWidth: .infinity, alignment: .leading)
  }
  static func axis(_ y: Double) -> String {
    guard y.isFinite, abs(y) < Double(Int64.max) else { return "" }
    let amount = UInt64(abs(y).rounded())
    if amount == 0 { return "0 B" }
    return (y < 0 ? "−" : "+") + (amount < 1000 ? "\(amount) B" : size(amount))
  }
  func trend(_ points: [Observation], start: Observation, end: Observation) -> some View {
    let origin = points.first?.total ?? 0
    let selected = points.first { $0.id == cursor }
    let position = points.firstIndex { $0.id == selected?.id }
    func step(_ direction: Int) {
      let current = points.firstIndex { $0.id == cursor }
      let next = (current ?? (direction > 0 ? -1 : points.count)) + direction
      if points.indices.contains(next) { cursor = points[next].id }
    }
    return VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text("Change since first scan in period").font(.headline)
        Spacer()
        Button("Previous scan", systemImage: "chevron.left") {
          step(-1)
        }.help("Previous scan (⌥←)").disabled(position == 0)
        Button("Next scan", systemImage: "chevron.right") {
          step(1)
        }.help("Next scan (⌥→)").disabled(position == points.count - 1)
      }.labelStyle(.iconOnly)
      Chart {
        ForEach(points) { point in
          PointMark(
            x: .value("Scan", point.date),
            y: .value(
              "Bytes", Double(Change(id: "Total", before: origin, after: point.total).delta))
          )
          .symbolSize(point.id == selected?.id ? 115 : 42)
          .accessibilityLabel(stamp(point)).accessibilityValue("\(point.total.formatted()) bytes")
          if point.id == start.id || point.id == end.id {
            RuleMark(x: .value("Comparison", point.date)).lineStyle(
              StrokeStyle(lineWidth: 1, dash: [3, 4])
            ).foregroundStyle(Color.secondary)
          }
        }
        if let selected {
          RuleMark(x: .value("Selected", selected.date)).foregroundStyle(.secondary)
        }
      }.chartYAxis {
        AxisMarks(values: .automatic(desiredCount: 4)) { value in
          AxisGridLine()
          AxisValueLabel {
            if let y = value.as(Double.self) {
              Text(Self.axis(y))
            }
          }
        }
      }.chartXScale(range: .plotDimension(padding: 12))
        .chartYScale(domain: .automatic(includesZero: true), range: .plotDimension(padding: 10))
        .chartOverlay { proxy in
          GeometryReader { geometry in
            if let anchor = proxy.plotFrame {
              let plot = geometry[anchor]
              ScanTargets(
                locations: points.compactMap { point in
                  proxy.position(forX: point.date).map { ($0, point.id, point.date) }
                }, cursor: $cursor, step: step
              )
              .frame(width: plot.width, height: plot.height)
              .position(x: plot.midX, y: plot.midY)
              .accessibilityHidden(true)
            }
          }
        }.frame(height: 145)
      if let selected {
        Text(
          "\(stamp(selected)) · \(selected.total.formatted()) bytes · "
            + Change(id: "Total", before: origin, after: selected.total).label
        ).monospacedDigit()
      } else {
        Text("Select a dot to inspect a complete scan. Gaps are unmeasured.").foregroundStyle(
          .secondary)
      }
    }
  }
  func stamp(_ point: Observation) -> String {
    if store.history.denseSeconds.contains(floor(point.date.timeIntervalSinceReferenceDate)) {
      return point.date.formatted(
        .dateTime.year().month().day().hour().minute().second().secondFraction(.fractional(3)))
    }
    return point.date.formatted(date: .abbreviated, time: .standard)
  }
  func dates(_ label: String, _ current: Observation, _ options: [Observation], _ from: Bool)
    -> some View
  {
    HStack {
      Text(label).frame(width: 40, alignment: .leading)
      Menu("\(stamp(current)) · \(size(current.total))") {
        ForEach(options) { p in
          Button("\(stamp(p)) · \(size(p.total))") {
            if from {
              store.history.startID = p.id
              store.history.endID = nil
            } else {
              store.history.endID = p.id
            }
          }
        }
      }
    }
  }
}

// Map to measured points in plot coordinates. Never infer a value between scans.
struct ScanTargets: NSViewRepresentable {
  let locations: [(CGFloat, UUID, Date)]
  @Binding var cursor: UUID?
  let step: (Int) -> Void
  final class Surface: NSView {
    var selectedDate: Date?
    var step: ((Int) -> Void)?
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
      guard event.type == .keyDown,
        event.modifierFlags.intersection([.command, .option, .control, .shift]) == .option,
        event.keyCode == 123 || event.keyCode == 124,
        !isHiddenOrHasHiddenAncestor, !(window?.firstResponder is NSTextView),
        let step
      else { return super.performKeyEquivalent(with: event) }
      step(event.keyCode == 123 ? -1 : 1)
      return true
    }
    var select: ((CGFloat) -> Void)?
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
      select?(convert(event.locationInWindow, from: nil).x)
    }
    override func mouseUp(with event: NSEvent) {}
  }
  func makeNSView(context: Context) -> Surface { Surface() }
  func updateNSView(_ view: Surface, context: Context) {
    view.selectedDate = locations.first { $0.1 == cursor }?.2
    view.step = step
    view.select = { x in cursor = locations.min { abs($0.0 - x) < abs($1.0 - x) }?.1 }
  }
}
