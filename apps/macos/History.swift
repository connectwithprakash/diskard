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
    return Self(volume: volume, roots: Data(hash.finalize()).base64EncodedString(), classifier: 2)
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

struct ScanInterval: Identifiable {
  let from, to: Observation
  var id: UUID { to.id }
  var net: Change { Change(id: "Total", before: from.total, after: to.total) }
  var contributor: Change? {
    let positive = net.delta > 0
    return to.changes(from: from).filter { positive ? $0.delta > 0 : $0.delta < 0 }.max {
      $0.delta.magnitude < $1.delta.magnitude
    }
  }
  static func biggest(_ points: [Observation]) -> [Self] {
    let intervals = zip(points, points.dropFirst()).compactMap { a, b -> Self? in
      guard a.scope == b.scope, a.date < b.date, a.total != b.total else { return nil }
      return Self(from: a, to: b)
    }
    return Array(
      intervals.sorted { a, b in
        let x = a.net.delta.magnitude
        let y = b.net.delta.magnitude
        return x == y ? a.to.date > b.to.date : x > y
      }.prefix(3))
  }
  static func segments(_ points: [Observation], calendar: Calendar = .current) -> [[Observation]] {
    var result = [[Observation]]()
    func closePair(_ i: Int) -> Bool {
      guard points.indices.contains(i), points.indices.contains(i + 1),
        points[i].scope == points[i + 1].scope
      else { return false }
      let seconds = points[i + 1].date.timeIntervalSince(points[i].date)
      return seconds > 0 && seconds < 3600
    }
    for (i, point) in points.enumerated() {
      if let previous = result.last?.last, previous.scope == point.scope,
        point.date.timeIntervalSince(previous.date) < 3600
          || !(closePair(i - 2) || closePair(i)),
        point.date > previous.date,
        let next = calendar.date(
          byAdding: .day, value: 2, to: calendar.startOfDay(for: previous.date)), point.date < next
      {
        result[result.count - 1].append(point)
      } else {
        result.append([point])
      }
    }
    return result
  }
}
struct HistorySelection {
  var preview: UUID?
  var pin: UUID?

  mutating func choose(_ point: Observation) {
    preview = nil
    pin = point.id
  }

  func displayed(in points: [Observation]) -> Observation? {
    if let preview, let point = points.first(where: { $0.id == preview }) { return point }
    return points.first { $0.id == pin }
  }
}

struct HistoryView: View {
  static let plotInset: CGFloat = 28
  @State private var selection = HistorySelection()
  @State private var composition = false

  static func nearest(_ date: Date, in points: [Observation]) -> Observation? {
    points.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
  }
  @ObservedObject var store: Store
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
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
        Divider()
        Toggle("Keep scan history", isOn: $store.history.enabled).toggleStyle(.switch)
        Text(
          store.history.enabled
            ? "Complete manual scans save category totals locally for 90 days."
            : "Turn on Keep scan history to save future manual scans. Saved totals expire after 90 days or can be erased in Settings."
        ).foregroundStyle(.secondary)
      }.frame(maxWidth: .infinity, alignment: .leading).padding(4)
    }
  }
  @ViewBuilder func comparisons(_ scope: ScanScope) -> some View {
    let points = store.history.window(scope: scope, now: Date())
    HStack {
      Text(store.scopeLabel).font(.headline)
      Spacer()
      Picker("Period", selection: $store.history.days) {
        ForEach([7, 30, 90], id: \.self) { Text("\($0) days").tag($0) }
      }.pickerStyle(.segmented).fixedSize().labelsHidden()
    }.onChange(of: store.history.days) {
      selection = HistorySelection()
      store.history.startID = nil
      store.history.endID = nil
    }
    if let first = points.first, let last = points.last {
      let start = points.first { $0.id == store.history.startID && $0.date < last.date } ?? first
      let end = points.first { $0.id == store.history.endID && $0.date > start.date } ?? last
      let change = Change(id: "Scanned", before: start.total, after: end.total)
      let changes = end.changes(from: start)
      VStack(alignment: .leading, spacing: 4) {
        HStack {
          Text("Measured · " + end.date.formatted(date: .abbreviated, time: .omitted))
          Spacer()
          Text("\(points.count) \(points.count == 1 ? "scan" : "scans") in this period")
        }.foregroundStyle(.secondary).font(.callout)
        HStack(alignment: .firstTextBaseline) {
          Text(size(end.total)).font(.largeTitle.weight(.semibold))
          if first.date < last.date {
            Text(change.label).bold().foregroundStyle(Color.accentColor).padding(.horizontal, 7)
              .padding(.vertical, 3).background(
                Color.accentColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 6)
              ).accessibilityLabel("Net change " + change.label)
          }
        }.monospacedDigit()
        if start.total != end.total && size(start.total) == size(end.total) {
          Text(exactBytes(start.total) + " → " + exactBytes(end.total))
            .font(.callout).monospacedDigit().fixedSize(horizontal: false, vertical: true)
        }
        if let top = changes.first, top.delta > 0 {
          Text(top.id + " grew the most (" + top.label + ").").foregroundStyle(.secondary)
        }
      }
      if first.date < last.date {
        trend(points, start: start, end: end)
        if start.id != first.id || end.id != last.id {
          Text(
            "From and To set the comparison dates. Chart changes use the first scan in the period."
          )
          .font(.callout).foregroundStyle(.secondary)
          Button("Compare full period") {
            store.history.startID = nil
            store.history.endID = nil
          }
        }
        dates("From", start, points.filter { $0.date < last.date }, true)
        dates("To", end, points.filter { $0.date > start.date }, false)
        if start.total != end.total && size(start.total) == size(end.total) {
          let total = Change(id: "Total", before: start.total, after: end.total)
          Text("Total · " + total.endpoints).monospacedDigit()
        }
        let intervals = ScanInterval.biggest(
          points.filter { $0.date >= start.date && $0.date <= end.date })
        if !intervals.isEmpty {
          VStack(alignment: .leading, spacing: 8) {
            Text("Biggest changes").font(.headline)
            ForEach(intervals) { interval in
              HStack {
                Image(systemName: interval.net.delta > 0 ? "arrow.up.right" : "arrow.down.right")
                  .foregroundStyle(.secondary)
                VStack(alignment: .leading) {
                  Text(intervalLabel(interval)).fixedSize(
                    horizontal: false, vertical: true)
                  if let c = interval.contributor {
                    Text("Top contributor · " + c.id + " " + c.label).foregroundStyle(.secondary)
                  }
                }
                Spacer()
                Text(interval.net.label).bold().monospacedDigit().fixedSize()
                if interval.from.id != start.id || interval.to.id != end.id {
                  Button("Compare") {
                    store.history.startID = interval.from.id
                    store.history.endID = interval.to.id
                    composition = false
                  }
                  .accessibilityLabel(
                    "Compare " + stamp(interval.from) + " to " + stamp(interval.to))
                }
              }
            }
          }.diskPanel()
        }
        Picker("Category breakdown", selection: $composition) {
          Text("Change by category").tag(false)
          Text("Storage at end").tag(true)
        }.pickerStyle(.segmented).labelsHidden()
        if composition {
          mix(end)
        } else {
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
          ForEach(changes.sorted { $0.delta.magnitude > $1.delta.magnitude }) { change in
            let slice = Slice(id: change.id, group: GroupSize(files: 0, bytes: change.after))
            let present = store.snapshot?.report.categories[change.id]?.files ?? 0 > 0
            Divider()
            HStack {
              Image(systemName: slice.symbol).foregroundStyle(slice.color).frame(width: 20)
              VStack(alignment: .leading) {
                Text(change.id).bold()
                Text(change.endpoints).monospacedDigit().foregroundStyle(.secondary)
              }
              Spacer()
              VStack(alignment: .trailing, spacing: 4) {
                Text(change.label).monospacedDigit()
                ShareBar(
                  bytes: change.delta.magnitude,
                  total: changes.map { $0.delta.magnitude }.max() ?? 0,
                  tint: slice.color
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
        }
      } else {
        mix(first)
        Text("Baseline · \(stamp(first)) · \(size(first.total))").bold()
        Text(
          store.history.enabled
            ? "Save another complete scan of the same locations to see changes."
            : "Turn on Keep scan history below, then scan the same locations again to see changes.")
      }
    } else {
      if let previous = store.history.points.last, let reason = scope.mismatch(previous.scope) {
        Text(reason).bold()
      }
      if store.history.enabled && !store.locations.isEmpty { Button("Scan now") { store.scan() } }
      Text(
        store.history.enabled
          ? "No matching scans in this period. Scan now to save a baseline."
          : "Turn on Keep scan history below, then scan again to save a baseline.")
    }
  }
  func mix(_ point: Observation) -> some View {
    let slices: [Slice] = point.bytes.map {
      Slice(id: $0.key, group: GroupSize(files: 0, bytes: $0.value))
    }
    let rows = slices.sorted { a, b in
      if a.group.bytes == b.group.bytes { return a.id < b.id }
      return a.group.bytes > b.group.bytes
    }
    let total = point.total
    return VStack(alignment: .leading, spacing: 12) {
      Text(stamp(point) + " · " + size(total)).font(.headline)
      ForEach(rows) { row in
        HStack {
          Image(systemName: row.symbol).foregroundStyle(row.color).frame(width: 20)
          Text(row.id)
          Spacer()
          ShareBar(bytes: row.group.bytes, total: total, tint: row.color).frame(maxWidth: 110)
          Text(size(row.group.bytes)).monospacedDigit().frame(minWidth: 75, alignment: .trailing)
          if total > 0 {
            Text(
              (Double(row.group.bytes) / Double(total)).formatted(
                .percent.precision(.fractionLength(0...1)))
            ).foregroundStyle(.secondary).frame(minWidth: 55, alignment: .trailing)
          }
        }.accessibilityElement(children: .combine)
      }
    }
  }
  static func axis(_ y: Double) -> String {
    guard y.isFinite, y == y.rounded(), abs(y) < Double(Int64.max) else { return "" }
    let amount = UInt64(abs(y).rounded())
    if amount == 0 { return "0 B" }
    return (y < 0 ? "−" : "+") + (amount < 1000 ? "\(amount) B" : size(amount))
  }
  static func relativeAxis(low: Double, high: Double) -> Bool {
    high > 0 && (high - low) < high * 0.01
  }
  func trend(_ points: [Observation], start: Observation, end: Observation) -> some View {
    let origin = points.first?.total ?? 0
    let selected = selection.displayed(in: points)
    let segments = ScanInterval.segments(points)
    let span = (points.last?.date ?? end.date).timeIntervalSince(points.first?.date ?? start.date)
    let low = Double(points.map(\.total).min() ?? 0)
    let high = Double(points.map(\.total).max() ?? 0)
    let margin = max(1, (high - low) * 0.12)
    let relative = Self.relativeAxis(low: low, high: high)
    let offset = relative ? Double(origin) : 0
    let floorValue = max(0, low - margin) - offset
    let position = points.firstIndex { $0.id == selection.pin }
    func step(_ direction: Int) {
      selection.preview = nil
      let current = points.firstIndex { $0.id == selection.pin }
      let next = (current ?? (direction > 0 ? -1 : points.count)) + direction
      if points.indices.contains(next) { selection.pin = points[next].id }
    }
    return VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text(relative ? "Change since first scan in period" : "Storage trend").font(.headline)
        Spacer()
        Menu("Choose scan") {
          ForEach(points.reversed()) { point in
            Button(stamp(point)) { selection.choose(point) }
          }
        }.fixedSize().help("Pin a saved scan by timestamp")
        Button("Previous scan", systemImage: "chevron.left") {
          step(-1)
        }.help("Previous scan (⌥←)").disabled(position == 0)
        Button("Next scan", systemImage: "chevron.right") {
          step(1)
        }.help("Next scan (⌥→)").disabled(position == points.count - 1)
      }.labelStyle(.iconOnly)
      Chart {
        ForEach(segments, id: \.first?.id) { group in
          if group.count > 1 && points.count > 2 {
            ForEach(group) { point in
              AreaMark(
                x: .value("Scan", point.date), yStart: .value("Base", floorValue),
                yEnd: .value("Bytes", Double(point.total) - offset),
                series: .value("Run", group[0].id.uuidString)
              )
              .foregroundStyle(
                LinearGradient(
                  colors: [Color.accentColor.opacity(0.24), Color.accentColor.opacity(0.02)],
                  startPoint: .top, endPoint: .bottom)
              ).accessibilityHidden(true)
              LineMark(
                x: .value("Scan", point.date), y: .value("Bytes", Double(point.total) - offset),
                series: .value("Run", group[0].id.uuidString)
              ).foregroundStyle(Color.accentColor).accessibilityHidden(true)
            }
          }
        }
        ForEach(points) { point in
          PointMark(
            x: .value("Scan", point.date),
            y: .value(
              "Bytes", Double(point.total) - offset)
          )
          .symbolSize(point.id == selected?.id ? 85 : 24)
          .accessibilityLabel(stamp(point)).accessibilityValue(exactBytes(point.total))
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
              Text(relative ? Self.axis(y) : String(Self.axis(y).drop(while: { $0 == "+" })))
            }
          }
        }
      }.chartXAxis {
        AxisMarks(values: .automatic(desiredCount: 4)) { value in
          AxisGridLine()
          AxisTick()
          if span < 4 * 86400 {
            // Automatic ticks can be minutes or hours for closely spaced scans.
            AxisValueLabel(anchor: .top, collisionResolution: .greedy)
          } else {
            AxisValueLabel(anchor: .top, collisionResolution: .greedy) {
              if let date = value.as(Date.self) {
                Text(date, format: .dateTime.month(.abbreviated).day()).fixedSize()
              }
            }
          }
        }
      }.chartXScale(range: .plotDimension(padding: Self.plotInset))
        .chartYScale(
          domain: floorValue...(high + margin - offset), range: .plotDimension(padding: 10)
        )
        .chartOverlay { proxy in
          GeometryReader { geometry in
            if let anchor = proxy.plotFrame {
              let plot = geometry[anchor]
              let marks = points.compactMap { point -> ScanTargets.Mark? in
                guard let x = proxy.position(forX: point.date),
                  let y = proxy.position(forY: Double(point.total) - offset)
                else { return nil }
                return ScanTargets.Mark(position: CGPoint(x: x, y: y), id: point.id, date: point.date)
              }
              ScanTargets(marks: marks, selection: $selection, step: step)
              .frame(width: plot.width, height: plot.height)
              .onContinuousHover { phase in
                if case .active(let location) = phase {
                  selection.preview = ScanTargets.hit(location, in: marks)?.id
                } else {
                  selection.preview = nil
                }
              }
              .position(x: plot.midX, y: plot.midY)
              .accessibilityHidden(true)
            }
          }
        }.frame(height: 165)
      if let selected {
        Text(
          "\(stamp(selected)) · \(exactBytes(selected.total)) · "
            + Change(id: "Total", before: origin, after: selected.total).label
            + " since first scan in period"
        ).monospacedDigit()
        if segments.count > 1 {
          Text("Gaps are unmeasured. Use Choose scan for overlapping points.").foregroundStyle(.secondary)
        }
      } else {
        Text("Click to pin or use Choose scan for overlapping points. Gaps are unmeasured.").foregroundStyle(
          .secondary)
      }
    }
  }
  func intervalLabel(_ interval: ScanInterval) -> String {
    let a = interval.from.date
    let b = interval.to.date
    if Calendar.current.isDate(a, inSameDayAs: b)
      || Calendar.current.component(.year, from: a) != Calendar.current.component(.year, from: b)
    {
      return stamp(interval.from) + " → " + stamp(interval.to)
    }
    return a.formatted(.dateTime.month().day()) + " → " + b.formatted(.dateTime.month().day())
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
  struct Mark {
    let position: CGPoint
    let id: UUID
    let date: Date
  }

  static func hit(_ location: CGPoint, in marks: [Mark]) -> Mark? {
    // Prefer the visible symbol. Away from symbols retain time-axis scrubbing.
    func distance(_ mark: Mark) -> CGFloat {
      hypot(mark.position.x - location.x, mark.position.y - location.y)
    }
    guard let nearest = marks.min(by: { distance($0) < distance($1) }) else { return nil }
    if distance(nearest) <= 7 { return nearest }
    return marks.min { abs($0.position.x - location.x) < abs($1.position.x - location.x) }
  }

  let marks: [Mark]
  @Binding var selection: HistorySelection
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
    override var isFlipped: Bool { true }
    var marks: [Mark] = []
    var select: ((CGPoint) -> Void)?
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
      select?(convert(event.locationInWindow, from: nil))
    }
    override func mouseUp(with event: NSEvent) {}
  }
  func makeNSView(context: Context) -> Surface { Surface() }
  func updateNSView(_ view: Surface, context: Context) {
    view.marks = marks
    view.selectedDate = marks.first { $0.id == selection.pin }?.date
    view.step = step
    view.select = { location in
      selection.preview = nil
      selection.pin = Self.hit(location, in: marks)?.id
    }
  }
}
