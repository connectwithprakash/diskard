import QuickLook
import SwiftUI
import UniformTypeIdentifiers

struct ItemQuery: Encodable, Equatable, Sendable {
  let category: String
  var inventory = false
  var flat = false
  var offset = 0
  var group: String?
  var location: String?
  var search = ""
  var `extension` = ""
  var minimum: UInt64 = 0
  var before: Int64?
  var sort = "Size"
  var ascending = false
  var expanded = Set<String>()
  var collapsed = Set<String>()
  var page = 0
  var focus: String?

  var filtering: Bool {
    location != nil || !search.isEmpty || !`extension`.isEmpty || minimum != 0 || before != nil
  }
  var sortSymbol: String { ascending ? "arrow.up" : "arrow.down" }
  mutating func resetFilters() {
    location = nil
    search = ""
    self.extension = ""
    minimum = 0
    before = nil
    collapsed.removeAll()
  }
  mutating func toggle(_ row: ItemRow) {
    if search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      if row.expanded { expanded.remove(row.path) } else { expanded.insert(row.path) }
    } else {
      if row.expanded { collapsed.insert(row.path) } else { collapsed.remove(row.path) }
    }
    focus = row.path
  }
}

struct ItemPage: Decodable, Sendable {
  let page, total: Int
  let bundles: Int?
  var summary: String {
    let count = bundles.map { "\($0) " + ($0 == 1 ? "app" : "apps") } ?? fileCount(files)
    return count + " · " + size(bytes)
  }
  let offset: Int?
  let files, bytes: UInt64
  let focus: String?
  let rows: [ItemRow]
}

struct ItemRow: Codable, Identifiable, Sendable {
  let path: String
  var namesake: Bool? = nil
  let depth: Int
  let folder, expanded: Bool
  let files, bytes: UInt64
  let modified: Int64?
  let identity: String?
  var sampleCloudState: String? {
    guard identity?.hasPrefix("0:") == true,
      url.deletingLastPathComponent().path == DemoLibrary.cloud else { return nil }
    return url.deletingPathExtension().lastPathComponent
  }
  var sampleAccess: ItemAccess { sampleCloudState == "Online only" ? .unavailable : .local }
  var sampleExcerpt: String {
    if path == DemoLibrary.downloads + "/Notes.txt" && bytes == 7 { return "Packing" }
    let line =
      path.hasPrefix(DemoLibrary.downloads + "/")
      ? "Packing list for the lake trip" : "Project notes · " + name
    return String(decoding: line.utf8.prefix(Int(clamping: bytes)), as: UTF8.self)
  }
  var id: String { path }
  var url: URL { URL(fileURLWithPath: path, isDirectory: folder) }
  var name: String { path == "/" ? "Startup disk" : url.lastPathComponent }
  var date: String {
    guard let modified else { return "Unknown" }
    return Date(timeIntervalSince1970: Double(modified)).formatted(
      date: .abbreviated, time: .shortened)
  }
  var kind: String {
    if folder { return "Folder" }
    return UTType(filenameExtension: url.pathExtension)?.localizedDescription
      ?? (url.pathExtension.isEmpty ? "Unknown" : url.pathExtension.uppercased())
  }
  var previewType: Bool {
    guard !folder else { return false }
    if ["txt", "pdf", "rtf", "png", "jpg", "jpeg"].contains(url.pathExtension.lowercased()) {
      return true
    }
    guard let type = UTType(filenameExtension: url.pathExtension) else { return false }
    return [UTType.plainText, .image, .pdf, .rtf].contains { type.conforms(to: $0) }
  }

  static func resident(flags: UInt32, name: String) -> Bool {
    flags & UInt32(bitPattern: SF_DATALESS) == 0 && !name.lowercased().hasSuffix(".icloud")
  }
  static func canOpen(
    local: Bool?, readable: Bool?, ubiquitous: Bool?, status: URLUbiquitousItemDownloadingStatus?
  ) -> Bool {
    guard local == true, readable == true else { return false }
    if ubiquitous == true { return status == .current || status == .downloaded }
    return status == nil || status == .current || status == .downloaded
  }

  // Inspect metadata only. Never probe document contents or follow a substituted link.
  static func pathAccess(_ path: String, info: inout stat) -> ItemAccess {
    guard path.hasPrefix("/"), !path.utf8.contains(0) else { return .changed }
    var current = ""
    for component in path.split(separator: "/") {
      guard component != ".." else { return .changed }
      current += "/" + component
      guard lstat(current, &info) == 0, info.st_mode & S_IFMT != S_IFLNK else { return .changed }
      guard Self.resident(flags: info.st_flags, name: String(component)) else {
        return .unavailable
      }
    }
    return .local
  }

  func access() -> ItemAccess {
    guard !folder, let identity else { return .changed }
    var info = stat()
    let checked = Self.pathAccess(path, info: &info)
    guard checked == .local else { return checked }
    let stamp = info.st_mtimespec
    let token =
      "\(UInt32(bitPattern: info.st_dev)):\(info.st_ino):\(info.st_size):\(stamp.tv_sec):\(stamp.tv_nsec)"
    guard info.st_mode & S_IFMT == S_IFREG, token == identity else { return .changed }
    guard
      let v = try? url.resourceValues(forKeys: [
        .volumeIsLocalKey, .isUbiquitousItemKey, .ubiquitousItemDownloadingStatusKey,
        .isReadableKey,
      ]),
      Self.canOpen(
        local: v.volumeIsLocal, readable: v.isReadable, ubiquitous: v.isUbiquitousItem,
        status: v.ubiquitousItemDownloadingStatus)
    else { return .unavailable }
    return .local

  }
}
enum ItemAccess { case local, changed, unavailable }

// Shared references keep the immutable Rust allocation alive across async queries.
final class ScanIndex: @unchecked Sendable {
  let raw: UnsafeMutableRawPointer
  init(_ raw: UnsafeMutableRawPointer) { self.raw = raw }
  deinit {
    let address = UInt(bitPattern: raw)
    DispatchQueue.global(qos: .utility).async {
      diskard_drop_index(UnsafeMutableRawPointer(bitPattern: address))
    }
  }
  func page(_ query: ItemQuery) -> ItemPage? {
    guard let bytes = try? JSONEncoder().encode(query),
      let result = diskard_page(raw, String(decoding: bytes, as: UTF8.self))
    else { return nil }
    defer { diskard_free(result) }
    return try? JSONDecoder().decode(
      ItemPage.self, from: Data(bytes: result, count: strlen(result)))
  }
}

private actor Reader {
  static let shared = Reader()
  func page(_ index: ScanIndex, _ q: ItemQuery) -> ItemPage? {
    guard !Task.isCancelled else { return nil }
    return index.page(q)
  }
}

@MainActor final class Investigation: ObservableObject {
  @Published var query: ItemQuery
  @Published var result: ItemPage?
  @Published var busy = false
  @Published var notice = ""
  @Published var inspected: ItemRow?
  @Published var preview: URL?
  @Published var demoPanel: String?
  var offset: CGFloat = 0
  @Published var anchor: String?
  // Input focus is independent of the inspected file and scroll anchor.
  var lastControl: String?
  weak var editorWindow: NSWindow?
  // Consume AppKit's initial select-all synchronously, before the next key event.
  var pendingEdit: (field: String, text: String, range: NSRange)?
  var editRanges: [String: (String, NSRange)] = [:]
  func range(for field: String, text: String) -> NSRange? {
    guard let (saved, range) = editRanges[field], saved == text,
      Range(range, in: text) != nil
    else { return nil }
    return range
  }
  func returningControl(_ paths: [String]) -> String? {
    guard let target = lastControl else { return nil }
    return target == "extension" || paths.contains(target) ? target : "search"
  }
  @Published var focused: String?
  @Published var days = 0
  @Published var access: ItemAccess = .unavailable
  private var job: Task<Void, Never>?
  private weak var generation: ScanIndex?
  let isDemo: Bool
  init(_ name: String, isDemo: Bool = false) {
    self.isDemo = isDemo
    query = ItemQuery(category: name)
  }
  private var folderOrder: (String, Bool)?
  func showFiles(_ flat: Bool, in index: ScanIndex) {
    guard query.category != "Applications", query.flat != flat else { return }
    if flat {
      folderOrder = (query.sort, query.ascending)
      query.sort = "Size"
      query.ascending = false
    } else if let folderOrder {
      (query.sort, query.ascending) = folderOrder
    }
    query.flat = flat
    result = nil
    resetResults(index, delay: false)
  }
  func resetResults(_ index: ScanIndex, delay: Bool) {
    query.page = 0
    query.focus = nil
    inspected = nil
    focused = nil
    offset = 0
    anchor = nil
    load(index, delay: delay)
  }
  func resume(_ index: ScanIndex) { if generation !== index || result == nil { load(index) } }
  func load(_ index: ScanIndex, delay: Bool = false) {
    job?.cancel()
    let changed = generation !== index
    let previous = inspected
    if changed {
      generation = index
      offset = 0
      preview = nil
      result = nil
      inspected = nil
      query.focus = focused ?? anchor
    }
    let request = query
    busy = true
    notice = ""
    job = Task { [weak self] in
      if delay { try? await Task.sleep(nanoseconds: 180_000_000) }
      guard !Task.isCancelled else { return }
      let page = await Reader.shared.page(index, request)
      guard let self, !Task.isCancelled else { return }
      busy = false
      result = page
      guard let page else {
        notice = "Couldn’t load this category. Rescan to try again."
        return
      }
      query.page = page.page
      query.focus = nil
      if let target = request.focus {
        focused = page.focus
        if changed && page.focus != target {
          notice =
            "The previous item is no longer visible. Returned to the nearest available location."
        }
        if let previous, let row = page.rows.first(where: { $0.path == previous.path }) {
          if row.identity == previous.identity {
            inspect(row)
          } else {
            notice = "The file changed. Inspect the new item before opening it."
          }
        }
      }
    }
  }
  func inspect(_ row: ItemRow) {
    focused = row.path
    inspected = row
    access = isDemo ? row.sampleAccess : row.access()
  }
  func open(_ row: ItemRow, quickLook: Bool) {
    guard inspected?.identity == row.identity, inspected?.path == row.path else { return }
    access = isDemo ? row.sampleAccess : row.access()
    guard access == .local else { return }
    if isDemo {
      demoPanel = quickLook ? "Sample preview" : "Sample location"
      return
    }
    if quickLook {
      if row.previewType { preview = row.url }
    } else {
      NSWorkspace.shared.activateFileViewerSelecting([row.url])
    }

  }
  func cancel() {
    job?.cancel()
    preview = nil
  }
}

struct ExplorerView: View {
  @ObservedObject var store: Store
  @ObservedObject var model: Investigation
  let index: ScanIndex
  @State private var restoreOnEntry = true
  @FocusState private var focus: String?
  func update(_ delay: Bool = false) {
    model.resetResults(index, delay: delay)
  }
  func field(_ key: WritableKeyPath<ItemQuery, String>) -> Binding<String> {
    Binding(
      get: { model.query[keyPath: key] },
      set: {
        guard model.query[keyPath: key] != $0 else { return }
        model.query[keyPath: key] = $0
        model.query.collapsed.removeAll()
        update(true)
      })
  }
  private var applications: Bool { model.query.category == "Applications" }
  private func column(_ key: String) -> some View {
    let active = model.query.sort == key
    return Button {
      model.query.ascending = active ? !model.query.ascending : key == "Name"
      model.query.sort = key
      model.query.focus = model.focused
      model.load(index)
    } label: {
      HStack(spacing: 4) {
        Text(key)
        if active { Image(systemName: model.query.sortSymbol).accessibilityHidden(true) }
      }.frame(minHeight: 24).contentShape(Rectangle())
    }.buttonStyle(.plain).foregroundStyle(active ? Color.primary : Color.secondary)
      .accessibilityLabel("Sort by " + key)
      .accessibilityValue(
        active ? (model.query.ascending ? "Ascending" : "Descending") : "Unsorted"
      )
      .help(
        key == "Modified"
          ? "Sort by latest matching file modification" : "Sort by " + key.lowercased())
  }
  @ViewBuilder var filters: some View {
    HStack(spacing: DiskStyle.gap) {
      DiskSearch(text: field(\.search), focus: $focus)
      if !applications {
        TextField("Extension", text: field(\.extension)).focused($focus, equals: "extension")
          .frame(width: DiskStyle.extensionWidth).textFieldStyle(.roundedBorder).accessibilityLabel(
            "File extension")
        Picker(
          "View",
          selection: Binding(
            get: { model.query.flat },
            set: { model.showFiles($0, in: index) }
          )
        ) {
          Text("By folder").tag(false)
          Text("All files").tag(true)
        }.labelsHidden().pickerStyle(.segmented).fixedSize()
          .accessibilityLabel("Group by folder or list individual files")
          .help("Choose All files to see the largest matching files across folders first.")
      }
    }
    HStack(spacing: DiskStyle.gap) {
      Menu(
        model.query.minimum == 0
          ? (applications ? "File size" : "Any size") : "≥ " + size(model.query.minimum)
      ) {
        ForEach([UInt64(0), 1000, 1_000_000, 100_000_000, 1_000_000_000], id: \.self) { n in
          Button(n == 0 ? "Any size" : size(n) + " or larger") {
            model.query.minimum = n
            update()
          }
        }
      }.fixedSize()
      Menu(model.days == 0 ? (applications ? "File age" : "Any age") : "> \(model.days)d") {
        ForEach([0, 7, 30, 90, 365], id: \.self) { d in
          Button(d == 0 ? "Any age" : "Older than \(d) days") {
            model.days = d
            model.query.before =
              d == 0 ? nil : Int64(Date().timeIntervalSince1970) - Int64(d * 86400)
            update()
          }
        }
      }.fixedSize()
      if model.query.filtering {
        Button("Clear filters") {
          model.days = 0
          model.query.resetFilters()
          update()
          focus = "search"
        }.accessibilityLabel("Reset search and filters")
      }
      if let page = model.result, page.total <= 100 {
        Spacer(minLength: 0)
        Text(page.summary).fontWeight(.medium)
          .monospacedDigit().multilineTextAlignment(.trailing)
      }
    }
  }
  func line(_ row: ItemRow) -> some View {
    Button {
      model.focused = row.path
      if row.folder {
        model.inspected = nil
        model.query.toggle(row)
        model.load(index)
      } else {
        model.inspect(row)
      }
    } label: {
      HStack {
        if store.plan.contains(row) {
          Image(
            systemName: store.plan.invalid.contains(row.key)
              ? "exclamationmark.triangle" : "checkmark.circle.fill"
          )
          .foregroundStyle(Color.accentColor).accessibilityLabel("In cleanup plan")
        }
        let app = applications && row.folder && row.depth == 0 && row.url.pathExtension == "app"
        if row.folder {
          Image(systemName: row.expanded ? "chevron.down" : "chevron.right").font(.caption).frame(
            width: 12)
        }
        Image(systemName: app ? "macwindow" : (row.folder ? "folder.fill" : "doc.text"))
          .font(.title2).foregroundStyle(Color.accentColor).accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 3) {
          Text(app ? row.url.deletingPathExtension().lastPathComponent : row.name)
            .fontWeight(.medium).lineLimit(2).truncationMode(.middle)
          if !app || row.expanded || row.namesake == true {
            Text(row.path)
              .font(.callout).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
          }
        }
        Spacer(minLength: 0)
        Text(
          row.modified.map {
            Date(timeIntervalSince1970: Double($0)).formatted(date: .abbreviated, time: .omitted)
          } ?? "Unknown"
        )
        .font(.callout).foregroundStyle(.secondary).lineLimit(1).frame(
          width: 108, alignment: .trailing
        ).help(row.date)
        VStack(alignment: .trailing, spacing: 4) {
          Text(size(row.bytes)).monospacedDigit()
          if app, let total = model.result?.bytes {
            ShareBar(bytes: row.bytes, total: total, tint: .accentColor)
          }
        }.frame(width: DiskStyle.sizeColumn, alignment: .trailing)
      }.padding(.leading, CGFloat(min(row.depth, 5)) * 10).padding(.horizontal, 8).frame(
        minHeight: model.inspected == nil ? 52 : 44
      )
      .background(
        model.focused == row.path ? Color.accentColor.opacity(0.13) : .clear,
        in: RoundedRectangle(cornerRadius: 7)
      ).contentShape(Rectangle())
    }.buttonStyle(.plain).focused($focus, equals: row.path).accessibilityHint(row.path).help(
      row.path)
  }
  @ViewBuilder var inspector: some View {
    if let row = model.inspected {
      Divider()
      let item = store.candidate(row)
      ScrollView {
        VStack(alignment: .leading, spacing: 4) {
          Text(row.path).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
          if store.isDemo, let state = row.sampleCloudState, state != "Local" {
            Label(state == "Downloaded" ? "Downloaded sample · Preview only. Cloud cleanup is protected." : "Online only · Metadata only. No download or cleanup.", systemImage: "icloud")
              .font(.callout)
          } else if let item {
            Text(item.risk).font(.callout).foregroundStyle(.secondary).fixedSize(
              horizontal: false, vertical: true)
          } else if model.access == .local {
            Label(
              store.lockReason(row), systemImage: "lock"
            ).font(.caption)
          }
        }.frame(maxWidth: .infinity, alignment: .leading)
      }.frame(maxHeight: 54)
      HStack {
        if store.plan.invalid.contains(row.key) {
          Button("Remove stale item") { store.plan.remove(row.key) }.accessibilityLabel(
            "Remove stale " + row.actionName)
        } else if store.retainedByPlan(row) {
          ReviewPlanButton(store: store, title: "Review plan").fixedSize()
        } else if item != nil {
          SelectionControl(store: store, row: row)
        } else if model.access == .changed {
          Text("File changed or missing. Rescan to refresh.")
        } else if model.access != .local || !row.previewType {
          Text("Metadata only")
        }
        Spacer()
        Button(store.copyForMode("Quick Look", "Sample preview")) {
          model.open(row, quickLook: true)
        }.disabled(
          model.access != .local || !row.previewType)
        Button(store.copyForMode("Reveal in Finder", "Sample location")) {
          model.open(row, quickLook: false)
        }.disabled(
          model.access != .local)
      }
    }
  }
  var body: some View {
    VStack(alignment: .leading, spacing: DiskStyle.gap) {
      if model.query.category == "Other", model.query.group == nil,
        let locations = store.snapshot?.report.breakdown["Other"], !locations.isEmpty
      {
        HStack {
          Menu {
            Button("All locations") {
              model.query.location = nil
              update()
            }
            ForEach(locations, id: \.path) { entry in
              Button(entry.path + " · " + size(entry.size.bytes)) {
                model.query.location = entry.path
                if model.query.flat { update() } else { model.showFiles(true, in: index) }
              }
            }
          } label: {
            Text(model.query.location.map { URL(fileURLWithPath: $0).lastPathComponent }
              ?? "Largest locations").lineLimit(1).truncationMode(.middle)
          }.frame(maxWidth: 260, alignment: .leading)
          .accessibilityValue(model.query.location ?? "All locations")
          .help(model.query.location ?? "Inspect up to 100 locations ranked by Other bytes before filtering.")
          Spacer(minLength: 0)
          if let current = model.query.location {
            if let location = locations.first(where: { $0.path == current }) {
              Text(size(location.size.bytes) + " at scan").foregroundStyle(.secondary)
            }
          } else if let top = locations.first {
            Text("Largest · " + URL(fileURLWithPath: top.path).lastPathComponent + " · " + size(top.size.bytes))
              .lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary).help(top.path)
          }
        }
      }
      filters
      if !model.notice.isEmpty { Text(model.notice) }
      if let page = model.result {
        if page.total > 100 {
          HStack {
            Text(page.summary).fontWeight(.medium)
            Spacer()

            Button("Previous") { move(-1) }.disabled(page.page == 0)
            Text("\(page.page+1) of \((page.total+99)/100)")
            Button("Next") { move(1) }.disabled((page.page + 1) * 100 >= page.total)
          }
        }
        HStack {
          column("Name")
          Spacer()
          column("Modified").frame(width: 108, alignment: .trailing)
          column("Size").frame(width: DiskStyle.sizeColumn, alignment: .trailing)
        }.font(.callout.weight(.medium)).padding(.horizontal, 8)
        Divider()
        if page.rows.isEmpty {
          Label(
            applications ? "No matching apps" : "No matching files", systemImage: "magnifyingglass")
        }
        ScrollView {
          LazyVStack(spacing: 2) { ForEach(page.rows) { row in line(row) } }
            .padding(.bottom, 12).background(ScrollMemory(model: model, page: page.page))
            .scrollTargetLayout()
        }.scrollPosition(id: $model.anchor).id(page.page).disabled(model.busy)
        inspector
      }
      if model.busy { ProgressView().controlSize(.small) }
      PlanTray(store: store, visible: Set((model.result?.rows ?? []).map(\.key)))
    }
    .sheet(
      isPresented: Binding(
        get: { model.demoPanel != nil }, set: { if !$0 { model.demoPanel = nil } })
    ) {
      VStack(alignment: .leading, spacing: 16) {
        Text(model.demoPanel ?? "Demo").font(.title2.bold())
        if let row = model.inspected {
          Label(row.name, systemImage: "doc.text").bold()
          Text(row.path)
          if model.demoPanel == "Sample preview" {
            Text(row.sampleExcerpt).padding().background(.quaternary)
          }
          Text("Simulation only. No files or Finder windows opened.").foregroundStyle(.secondary)
        }
        Button("Done") { model.demoPanel = nil }.keyboardShortcut(.cancelAction)
      }.padding(DiskStyle.page).frame(width: 440)
    }
    .quickLookPreview($model.preview)
    .onAppear {
      model.resume(index)
    }
    .background(
      EditorWindow(model: model) {
        model.pendingEdit = nil
        if focus == "search", let editor = model.editorWindow?.firstResponder as? NSTextView,
          editor.isFieldEditor, editor.string == model.query.search
        {
          editor.selectAll(nil)
        } else {
          focus = "search"
        }
      }
    )
    .onReceive(NotificationCenter.default.publisher(for: NSTextView.didChangeSelectionNotification))
    { note in
      guard let key = model.pendingEdit?.field ?? focus, key == "search" || key == "extension",
        let editor = note.object as? NSTextView, editor.isFieldEditor,
        editor.window === model.editorWindow, editor === editor.window?.firstResponder,
        editor.string == (key == "search" ? model.query.search : model.query.extension)
      else { return }
      if let saved = model.pendingEdit, saved.text == editor.string {
        guard editor.selectedRange() == NSRange(location: 0, length: editor.string.utf16.count)
        else { return }
        model.pendingEdit = nil
        editor.setSelectedRange(saved.range)
        return
      }
      model.pendingEdit = nil
      model.editRanges[key] = (editor.string, editor.selectedRange())
    }
    .onChange(of: focus) { if let focus { model.lastControl = focus } }
    .onAppear { restoreInput() }
    .onChange(of: model.busy) { restoreInput() }
    .onDisappear { model.pendingEdit = nil }
    .onChange(of: ObjectIdentifier(index)) { model.load(index) }
    .onChange(of: model.demoPanel) { if model.demoPanel == nil { focus = model.focused } }
    .onChange(of: model.preview) { if model.preview == nil { focus = model.focused } }
  }
  private func restoreInput() {
    guard restoreOnEntry else { return }
    if model.busy && model.lastControl != "search" && model.lastControl != "extension" { return }
    restoreOnEntry = false
    guard focus == nil else { return }
    let target = model.returningControl(model.result?.rows.map(\.path) ?? [])
    let saved = target.flatMap { key in
      model.range(for: key, text: key == "search" ? model.query.search : model.query.extension)
    }
    if let target, let saved {
      model.pendingEdit = (
        target, target == "search" ? model.query.search : model.query.extension, saved
      )
    }
    focus = target
  }
  func move(_ delta: Int) {
    model.inspected = nil
    model.focused = nil
    model.offset = 0
    model.anchor = nil
    model.query.page = max(0, model.query.page + delta)
    model.load(index)
  }
}

// The clip view preserves partial rows that a SwiftUI row identifier cannot express.
private struct ScrollMemory: NSViewRepresentable {
  let model: Investigation
  let page: Int
  func makeNSView(context: Context) -> Probe {
    let view = Probe()
    view.session = model
    view.page = page
    return view
  }
  func updateNSView(_ nsView: Probe, context: Context) {}
  final class Probe: NSView {
    weak var session: Investigation?
    var page = 0
    override func viewDidMoveToWindow() {
      super.viewDidMoveToWindow()
      NotificationCenter.default.removeObserver(self)
      guard window != nil else { return }
      DispatchQueue.main.async { [weak self] in
        guard let self, self.window != nil, let scroll = self.enclosingScrollView,
          let session = self.session
        else { return }
        let clip = scroll.contentView
        if session.offset > 0 {
          clip.scroll(to: NSPoint(x: 0, y: session.offset))
          scroll.reflectScrolledClipView(clip)
        }
        clip.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(
          self, selector: #selector(self.moved), name: NSView.boundsDidChangeNotification,
          object: clip)
      }
    }
    @objc func moved() {
      guard let session, session.query.page == page, !session.busy, window != nil,
        let clip = enclosingScrollView?.contentView, clip.bounds.height > 0
      else { return }
      session.offset = max(0, clip.bounds.minY)
    }
  }
}

private struct EditorWindow: NSViewRepresentable {
  let model: Investigation
  let find: () -> Void
  final class Probe: NSView {
    weak var session: Investigation?
    var find: (() -> Void)?
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
      guard let window, window.isKeyWindow, event.window === window, window.attachedSheet == nil,
        event.type == .keyDown, event.charactersIgnoringModifiers == "f",
        event.modifierFlags.intersection([.command, .option, .shift, .control]) == .command,
        let find
      else { return super.performKeyEquivalent(with: event) }
      find()
      return true
    }
    override func viewDidMoveToWindow() {
      super.viewDidMoveToWindow()
      if let window { session?.editorWindow = window }
    }
  }
  func makeNSView(context: Context) -> Probe {
    let view = Probe()
    view.session = model
    return view
  }
  func updateNSView(_ nsView: Probe, context: Context) {
    nsView.session = model
    nsView.find = find
  }
}

// Only the returning window can deliver text here, before SwiftUI mounts the field.
// Apply edits directly to the saved range. Never retain or replay keyboard events.
@MainActor final class SearchHandoff: NSView {
  private var insert: ((String) -> Void)?
  override var acceptsFirstResponder: Bool { true }
  override func keyDown(with event: NSEvent) {
    guard event.modifierFlags.intersection([.command, .control, .function]).isEmpty,
      let text = event.characters, !text.isEmpty,
      text.rangeOfCharacter(from: .controlCharacters) == nil,
      let insert
    else {
      super.keyDown(with: event)
      return
    }
    insert(text)
  }
  func begin(_ window: NSWindow, store: Store, model: Investigation, field: String) {
    guard let content = window.contentView, window.attachedSheet == nil else { return }
    insert = { [weak store, weak window, weak model] text in
      guard let store, let window, let model, let index = store.index,
        window.attachedSheet == nil, store.selected == model.query.category,
        model.lastControl == field
      else { return }
      let key: WritableKeyPath<ItemQuery, String> = field == "search" ? \.search : \.extension
      let before = model.query[keyPath: key]
      let range =
        model.range(for: field, text: before) ?? NSRange(location: 0, length: before.utf16.count)
      let after = (before as NSString).replacingCharacters(in: range, with: text)
      model.editRanges[field] = (
        after, NSRange(location: range.location + text.utf16.count, length: 0)
      )
      model.query[keyPath: key] = after
      model.query.collapsed.removeAll()
      model.resetResults(index, delay: true)
    }
    content.addSubview(self)
    guard window.makeFirstResponder(self) else {
      removeFromSuperview()
      return
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
      self?.removeFromSuperview()
    }
  }
}
