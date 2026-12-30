import CryptoKit
import StoreKit
import SwiftUI

struct Discovery: Identifiable, Sendable {
  let file: ItemRow
  let reason: String
  var keep: ItemRow? = nil
  var id: String { file.key }

  static func visibilityHint(total: Int, visible: Int) -> String? {
    total > 0 && visible == 0 ? "All matches are hidden. Select Show hidden to see them." : nil
  }

  func keeperState(in plan: Planning) -> (label: String?, blocked: Bool) {
    let selected = plan.items.first { $0.id == file.key }
    if plan.items.contains(where: { $0.keep?.path == file.path }) {
      return ("Your plan keeps this copy.", true)
    }
    guard let keep else { return (nil, false) }
    if plan.items.contains(where: { $0.row.path == keep.path }) {
      return (
        "The matching copy is selected for cleanup. Remove it from the plan to keep it.",
        selected == nil
      )
    }
    if let selected {
      guard let retained = selected.keep else {
        return (
          "Selected elsewhere without a protected copy. Deselect and include here to keep the match.",
          false
        )
      }
      if plan.invalid.contains(selected.id) {
        return ("Selection unavailable. Review your plan.", false)
      }
      return ("Keep · " + retained.path, false)
    }
    return ("Keep if included · " + keep.path, false)
  }

  static func stream(_ row: ItemRow, _ body: (FileHandle) throws -> Void) throws {
    guard row.access() == .local else { throw CocoaError(.fileReadNoPermission) }
    let fd = open(row.path, O_RDONLY | O_NOFOLLOW_ANY | O_NONBLOCK | O_CLOEXEC)
    guard fd >= 0 else { throw CocoaError(.fileReadNoPermission) }
    let file = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    defer { try? file.close() }
    var s = stat()
    guard fstat(fd, &s) == 0, s.st_mode & S_IFMT == S_IFREG, s.st_uid == getuid(), s.st_nlink == 1,
      ItemRow.resident(flags: s.st_flags, name: row.name),
      row.identity
        == "\(UInt32(bitPattern:s.st_dev)):\(s.st_ino):\(s.st_size):\(s.st_mtimespec.tv_sec):\(s.st_mtimespec.tv_nsec)"
    else { throw CocoaError(.fileReadUnknown) }
    try body(file)
  }
  static func digest(_ row: ItemRow) throws -> Data {
    var hash = SHA256()
    try stream(row) { handle in
      while let data = try handle.read(upToCount: 1_048_576), !data.isEmpty {
        try Task.checkCancellation()
        hash.update(data: data)
      }
    }
    return Data(hash.finalize())
  }
  static func equal(_ a: ItemRow, _ b: ItemRow, home: String?) -> Bool {
    guard a.path != b.path, a.bytes == b.bytes,
      [a, b].allSatisfy({ Planning.allowed($0, home: home, cache: false) })
    else { return false }
    do {
      try stream(a) { left in
        try stream(b) { right in
          var count: UInt64 = 0
          while let data = try left.read(upToCount: 1_048_576), !data.isEmpty {
            try Task.checkCancellation()
            guard try right.read(upToCount: data.count) == data else {
              throw CocoaError(.fileReadCorruptFile)
            }
            count += UInt64(data.count)
          }
          guard count == a.bytes, (try right.read(upToCount: 1))?.isEmpty != false else {
            throw CocoaError(.fileReadUnknown)
          }
        }
      }
      return a.access() == .local && b.access() == .local
    } catch { return false }
  }
  static func qualifies(bytes: UInt64, installer: Bool, modified: Int64?, now: Int64) -> Bool {
    bytes >= 100_000_000 || (installer && (modified ?? Int64.max) < now - 90 * 86400)
  }
  static func find(
    _ index: ScanIndex, categories: [String], home: String?, demo: Bool, duplicates: Bool
  ) throws -> [Discovery] {
    let now = Int64(Date().timeIntervalSince1970)
    var result = [Discovery]()
    var buckets = [UInt64: [ItemRow]]()
    let root = demo ? DemoLibrary.mac : home
    guard let root else { throw CocoaError(.fileReadNoPermission) }
    for category in categories.sorted() {
      var query = ItemQuery(category: category, inventory: true, minimum: duplicates ? 1 : 0)
      while true {
        try Task.checkCancellation()
        guard let batch = index.page(query) else { throw CocoaError(.fileReadUnknown) }
        for row in batch.rows where Planning.personalPath(row, home: root) {
          if duplicates {
            buckets[row.bytes, default: []].append(row)
            continue
          }
          let installer = ["pkg", "dmg"].contains(row.url.pathExtension.lowercased())
          let old = qualifies(bytes: 0, installer: installer, modified: row.modified, now: now)
          guard qualifies(bytes: row.bytes, installer: installer, modified: row.modified, now: now),
            Planning.allowed(row, home: home, cache: false, isDemo: demo)
          else { continue }
          result.append(
            Discovery(
              file: row,
              reason: old ? "Installer modified over 90 days ago" : "Large file · 100 MB or more"))
        }
        if batch.page >= batch.total { break }
        query.page = batch.page
        query.offset = batch.offset ?? 0
      }
    }
    for group in buckets.values where group.count > 1 {
      var originals = [Data: ItemRow]()
      for row in group.sorted(by: { $0.path < $1.path }) {
        try Task.checkCancellation()
        guard Planning.allowed(row, home: home, cache: false, isDemo: demo) else { continue }
        let key: Data
        if demo {
          guard row.path.hasPrefix(DemoLibrary.mac + "/Documents/Research/Field notes"),
            row.bytes == 300000
          else { continue }
          key = Data()
        } else {
          guard let digest = try? digest(row) else { continue }
          key = digest
        }
        if let other = originals[key] {
          if demo || equal(row, other, home: home) {
            result.append(
              Discovery(
                file: row, reason: demo ? "Simulated duplicate" : "Identical contents", keep: other)
            )
          }
        } else {
          originals[key] = row
        }
      }
    }
    try Task.checkCancellation()
    return result.sorted {
      $0.file.bytes == $1.file.bytes ? $0.file.path < $1.file.path : $0.file.bytes > $1.file.bytes
    }
  }
}

// Preserve a distinct keyboard and accessibility target inside each discovery row.
// A lazy row can be re-created after scrolling. Consume a focus request only once.
final class DiscoveryFocus {
  var consumed = false
}

struct VisibilityButton: NSViewRepresentable {
  let title: String
  let row: ItemRow
  let request: DiscoveryFocus?
  let action: () -> Void
  final class Control: NSButton {
    var handler: (() -> Void)?
    var navigate: ((String?, Int) -> Void)?
    var rowKey: String?
    private weak var request: DiscoveryFocus?
    func requestFocus(_ token: DiscoveryFocus?) {
      request = token
      applyFocus()
    }
    override func viewDidMoveToWindow() {
      super.viewDidMoveToWindow()
      applyFocus()
    }
    private func applyFocus() {
      guard request?.consumed == false, window != nil else { return }
      DispatchQueue.main.async { [weak self] in
        guard let self, let request, !request.consumed, let window else { return }
        request.consumed = window.makeFirstResponder(self)
      }
    }
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
      guard let navigate, event.type == .keyDown,
        event.modifierFlags.intersection([.option, .command, .shift, .control]) == .option,
        event.keyCode == 125 || event.keyCode == 126,
        !(window?.firstResponder is NSTextView), !isHiddenOrHasHiddenAncestor
      else { return super.performKeyEquivalent(with: event) }
      navigate((window?.firstResponder as? Control)?.rowKey, event.keyCode == 125 ? 1 : -1)
      return true
    }
    override var acceptsFirstResponder: Bool { isEnabled }
    override var canBecomeKeyView: Bool { isEnabled && !isHiddenOrHasHiddenAncestor }
    @objc func activateVisibility() { handler?() }
    override func keyDown(with event: NSEvent) {
      if event.keyCode == 49
        && event.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty
      {
        if !event.isARepeat { performClick(nil) }
      } else {
        super.keyDown(with: event)
      }
    }
  }
  func makeNSView(context: Context) -> Control {
    let button = Control()
    button.bezelStyle = .rounded
    button.setButtonType(.momentaryPushIn)
    button.target = button
    button.action = #selector(Control.activateVisibility)
    return button
  }
  func updateNSView(_ button: Control, context: Context) {
    button.title = title
    button.setAccessibilityLabel(title + " " + row.actionName)
    button.setAccessibilityIdentifier("discovery-visibility-" + row.fingerprint)
    button.rowKey = row.key
    button.requestFocus(request)
    button.handler = action
    button.invalidateIntrinsicContentSize()
  }
}

// Keep the reversal control in the same AppKit key loop as the row actions.
struct HiddenFilesToggle: NSViewRepresentable {
  @Binding var shown: Bool
  let request: DiscoveryFocus?
  let navigate: (String?, Int) -> Void
  func makeNSView(context: Context) -> VisibilityButton.Control {
    let button = VisibilityButton.Control()
    button.setButtonType(.switch)
    button.title = "Show hidden"
    button.target = button
    button.action = #selector(VisibilityButton.Control.activateVisibility)
    return button
  }
  func updateNSView(_ button: VisibilityButton.Control, context: Context) {
    button.state = shown ? .on : .off
    button.handler = { shown.toggle() }
    button.navigate = navigate
    button.requestFocus(request)
  }
}

struct StorageTools: View {
  @ObservedObject var store: Store
  @State private var tab: Int
  init(store: Store, initialTab: Int = 0, initialResults: [Discovery] = []) {
    _results = State(initialValue: initialResults)
    _hidden = State(initialValue: initialResults.contains { store.plan.hidden($0.file) })
    self.store = store
    _tab = State(initialValue: initialTab)
  }
  @State private var results: [Discovery]
  @State private var busy = false
  @State private var status = ""
  @State private var operation: Task<[Discovery], Error>?
  @State private var hidden = false
  @State private var focusRequest: DiscoveryFocus?
  @State private var focusKey: String?
  func focusAction(_ key: String?) {
    focusKey = key
    focusRequest = DiscoveryFocus()
  }
  @State private var generation = UUID()
  static func tiles(_ slices: [Slice], in rect: CGRect) -> [(Slice, CGRect)] {
    let items = slices.filter { $0.group.bytes > 0 }
    guard let first = items.first else { return [] }
    if items.count == 1 { return [(first, rect)] }
    let total = items.reduce(0.0) { $0 + Double($1.group.bytes) }
    var n = 1
    var sum = Double(first.group.bytes)
    while sum < total / 2 && n < items.count - 1 {
      sum += Double(items[n].group.bytes)
      n += 1
    }
    let wide = rect.width > rect.height
    let (a, b) = rect.divided(
      atDistance: (wide ? rect.width : rect.height) * sum / total,
      from: wide ? .minXEdge : .minYEdge)
    return tiles(Array(items.prefix(n)), in: a) + tiles(Array(items.dropFirst(n)), in: b)
  }
  func stop() {
    generation = UUID()
    operation?.cancel()
    operation = nil
    busy = false
  }
  func run() {
    guard let index = store.index, let report = store.snapshot?.report, store.canPlan else {
      return
    }
    let demo = store.isDemo
    let home = store.plan.root
    let duplicates = tab == 2
    let categories = Array(report.categories.keys)
    let token = UUID()
    focusRequest = nil
    generation = token
    busy = true
    status = ""
    results = []
    let task = Task.detached(priority: .utility) {
      try Discovery.find(
        index, categories: categories, home: home, demo: demo, duplicates: duplicates)
    }
    operation = task
    Task {
      let response = await task.result
      guard generation == token else { return }
      busy = false
      guard index === store.index, store.canPlan else {
        status = "Scan changed. Refresh and try again."
        return
      }
      switch response {
      case .success(let items):
        if duplicates { store.plan.rememberMatches(items) }
        results = items
        status = items.isEmpty ? "No eligible matches in scanned locations." : ""
      case .failure: status = "Couldn’t finish checking files. Try again."
      }
    }
  }
  func open(_ category: String) {
    store.toolsOpen = false
    store.selected = category
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Text("Explore storage").font(.title2.bold())
        Spacer()
        Button("Done") { store.toolsOpen = false }.keyboardShortcut(.cancelAction)
      }
      Picker("View", selection: $tab) {
        Text("Storage map").tag(0)
        Text("Large files & installers").tag(1)
        Text("Duplicates").tag(2)
      }.labelsHidden().pickerStyle(.segmented)
      if tab == 0, let report = store.snapshot?.report {
        GeometryReader { area in
          ForEach(Self.tiles(report.slices, in: CGRect(origin: .zero, size: area.size)), id: \.0.id)
          { slice, rect in
            Button {
              open(slice.id)
            } label: {
              ZStack {
                RoundedRectangle(cornerRadius: 6).fill(slice.color.opacity(0.22))
                if rect.width > 74 && rect.height > 42 {
                  VStack {
                    Text(slice.id).bold().lineLimit(1).minimumScaleFactor(0.8)
                    Text(size(slice.group.bytes))
                  }.padding(4)
                }
              }.frame(width: max(0, rect.width - 2), height: max(0, rect.height - 2)).clipped()
            }.buttonStyle(.plain).help(slice.id + " · " + size(slice.group.bytes)).position(
              x: rect.midX, y: rect.midY
            ).accessibilityLabel(
              slice.id + ", " + size(slice.group.bytes))
          }
        }.frame(height: 164)
        ScrollView {
          VStack(spacing: 10) {
            ForEach(report.slices) { slice in
              Button {
                open(slice.id)
              } label: {
                HStack {
                  Label(slice.id, systemImage: slice.symbol)
                  Spacer()
                  Text(size(slice.group.bytes))
                }.contentShape(Rectangle())
              }.buttonStyle(.plain)
            }
          }
        }
      } else {
        Text(
          tab == 2
            ? store.copyForMode(
              "Compare eligible local files byte for byte. Large files can take time. Include a file here to protect its matching copy.",
              "Compare fictional files only. No personal files are read.")
            : "Review personal files of 100 MB or more and installers last modified more than 90 days ago. Check that you still need each file."
        ).fixedSize(horizontal: false, vertical: true)
        ScrollViewReader { proxy in
          let visible = results.filter { hidden || !store.plan.hidden($0.file) }
          HStack {
            if busy {
              ProgressView().controlSize(.small)
              Button("Stop") {
                stop()
                status = "Stopped."
              }
            } else {
              Button(tab == 2 ? "Compare files" : "Find files") { run() }.scanAction()
            }
            Spacer()
            if !visible.isEmpty {
              Text("⌥↑ ↓ to focus · Space to toggle").font(.caption).foregroundStyle(.secondary)
            }
            HiddenFilesToggle(shown: $hidden, request: focusKey == nil ? focusRequest : nil) {
              current, direction in
              let index = current.flatMap { key in visible.firstIndex { $0.id == key } }
              let next = (index ?? (direction > 0 ? -1 : visible.count)) + direction
              if visible.indices.contains(next) {
                let key = visible[next].id
                focusAction(key)
                proxy.scrollTo(key, anchor: .center)
              } else {
                focusAction(nil)
              }
            }.fixedSize()
          }
          if !status.isEmpty { Text(status).foregroundStyle(.secondary) }
          if let hint = Discovery.visibilityHint(total: results.count, visible: visible.count) {
            Text(hint).foregroundStyle(.secondary)
          }
          ScrollView {
            LazyVStack(alignment: .leading, spacing: 8) {
              ForEach(visible) { match in
                VStack(alignment: .leading, spacing: 5) {
                  HStack {
                    Text(match.reason).font(.headline)
                    Spacer()
                    Text(size(match.file.bytes))
                  }
                  Text(match.file.path).textSelection(.enabled)
                  let keeper = match.keeperState(in: store.plan)
                  if let label = keeper.label {
                    Text(label).foregroundStyle(.secondary).textSelection(.enabled)
                  }
                  HStack {
                    let row = match.file
                    Toggle(
                      "Include in cleanup",
                      isOn: Binding(
                        get: { store.plan.contains(row) },
                        set: { value in
                          if !value {
                            store.plan.remove(row.key)
                          } else if var item = store.candidate(row) {
                            item.keep = match.keep
                            store.plan.add(item)
                          }
                        })
                    ).disabled(keeper.blocked).accessibilityLabel(
                      "Include " + row.actionName + " in cleanup")
                    Spacer()
                    if !store.isDemo {
                      Button("Reveal") {
                        if row.access() == .local {
                          status = ""
                          NSWorkspace.shared.activateFileViewerSelecting([row.url])
                        } else {
                          status = "File unavailable. Choose Done and rescan before revealing it."
                        }
                      }.accessibilityLabel("Reveal in Finder, " + row.actionName)
                    }
                    let excluded = store.plan.hidden(row)
                    let action = excluded ? "Unhide" : "Hide"
                    VisibilityButton(
                      title: action, row: row, request: focusKey == row.key ? focusRequest : nil
                    ) {
                      store.plan.hide(row, !excluded)
                      if !hidden { focusAction(nil) }
                    }.fixedSize()
                  }
                }.padding(.vertical, 5).accessibilityElement(children: .contain)
                Divider()
              }
            }.padding(4)
          }
        }
        Text("\(store.plan.items.count) selected · Choose Done to review your plan.")
          .foregroundStyle(.secondary)
      }
    }.padding(20).frame(width: 560, height: 410)
      .onChange(of: tab) {
        focusRequest = nil
        stop()
        results = []
        status = ""
      }.onDisappear { stop() }
  }
}

struct MonitorSettings: View {
  @ObservedObject var store: Store
  var body: some View {
    Section("Storage monitoring") {
      Picker("Refresh", selection: $store.interval) {
        Text("Off").tag(0)
        Text("Daily").tag(1)
        Text("Weekly").tag(7)
      }
      if let due = store.nextScan {
        Text("Next refresh · " + due.formatted())
        Text("Runs while Overview is open. Pauses during cleanup. Never moves files.").font(
          .caption)
      }
      if let space = store.capacityNow {
        Label(
          size(space.free) + " available" + (space.free < 10_000_000_000 ? " · Low space" : ""),
          systemImage: "internaldrive")
      }
    }
  }
}

struct TipSettings: View {
  static let id = "org.diskard.Mac.tip.coffee"
  static func settleTips() async {
    for await update in StoreKit.Transaction.unfinished {
      if case .verified(let tip) = update, tip.productID == id { await tip.finish() }
    }
    for await update in StoreKit.Transaction.updates {
      if case .verified(let tip) = update, tip.productID == id { await tip.finish() }
    }
  }
  @State private var product: Product?
  @State private var status = ""
  @State private var busy = false
  var body: some View {
    Section("Support Diskard") {
      Text("All features are free. A one-time tip helps fund development.")
      Button(product.map { "Leave a tip · " + $0.displayPrice } ?? "Check tip availability") {
        busy = true
        Task {
          defer { busy = false }
          do {
            if let product {
              switch try await product.purchase() {
              case .success(.verified(let transaction)) where transaction.productID == Self.id:
                await transaction.finish()
                status = "Thank you for supporting Diskard."
              case .userCancelled: status = "Cancelled."
              case .pending: status = "Awaiting approval."
              default: status = "Purchase couldn’t be verified."
              }
            } else {
              product = try await Product.products(for: [Self.id]).first { $0.type == .consumable }
              status = product == nil ? "Tips are unavailable in this build." : ""
            }
          } catch { status = "Store unavailable. Please try later." }
        }
      }.disabled(busy)
      if !status.isEmpty { Text(status) }
    }
  }
}
