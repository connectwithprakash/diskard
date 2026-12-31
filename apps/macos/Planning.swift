import CryptoKit
import SwiftUI

extension ItemRow {
  var planName: String {
    if name.count == 124 && path.contains("/.npm/_cacache/") {
      return "npm package cache"
    }
    return name
  }
  var actionName: String {
    let location = planName == name ? url.deletingLastPathComponent().path : path
    return "\(planName), \(size(bytes)), \(location)"
  }
  var key: String { path + "\u{0}" + (identity ?? "") }
  var fingerprint: String {
    SHA256.hash(data: Data(key.utf8)).map { String(format: "%02x", $0) }.joined()
  }
}

struct PlannedItem: Identifiable {
  let row: ItemRow
  let cache: Bool
  var keep: ItemRow? = nil
  var id: String { row.key }
  var risk: String {
    if keep != nil {
      return "Matching copy retained at the Keep location. Review both paths before continuing."
    }
    if cache {
      return "npm cache · Packages may need to download again. Offline installs may fail."
    }
    if row.url.pathExtension == "o" {
      return "Xcode object · Listed by the linker. The next build may recompile this file."
    }
    if row.url.pathExtension == "xcactivitylog" {
      return
        "Xcode build log · Registered in the build manifest. Moving it removes diagnostic history."
    }
    if ["dmg", "pkg", "zip"].contains(row.url.pathExtension.lowercased()) {
      return "Archive or installer · Keep a copy if you cannot download it again."
    }
    return "Personal file · This may be your only copy."
  }
}

struct Planning {
  static let home: String? = {
    var user = passwd()
    var result: UnsafeMutablePointer<passwd>?
    var buffer = [CChar](repeating: 0, count: 16384)
    guard getpwuid_r(getuid(), &user, &buffer, buffer.count, &result) == 0, result != nil,
      let path = user.pw_dir
    else { return nil }
    return String(validatingCString: path)

  }()
  let root: String?
  private let defaults: UserDefaults?
  private(set) var excluded: Set<String>
  private(set) var items: [PlannedItem] = []
  private(set) var invalid = Set<String>()
  var reviewing = false
  var showingExcluded = false
  var expanded = false
  var checked = false
  // Session-only evidence, keyed by path plus scan identity. A match observed
  // outside Review does not silently turn an ordinary selection into a Keep.
  private var comparisons: [String: String] = [:]
  private(set) var comparisonRan = false
  mutating func rememberMatches(_ matches: [Discovery]) {
    comparisonRan = true
    for match in matches {
      if let keep = match.keep { comparisons[match.file.key] = keep.key }
    }
    checked = false
  }
  mutating func forgetMatches() {
    comparisonRan = false
    comparisons.removeAll()
    checked = false
  }
  var conflictingIDs: Set<String> {
    guard !comparisons.isEmpty else { return [] }
    let selected = Set(items.map(\.id))
    var conflicts = Set<String>()
    for id in selected {
      if let other = comparisons[id], selected.contains(other) {
        conflicts.insert(id)
        conflicts.insert(other)
      }
    }
    return conflicts
  }
  let isDemo: Bool
  init(home: String?, defaults: UserDefaults?, isDemo: Bool = false) {
    self.isDemo = isDemo
    root = home
    self.defaults = defaults
    excluded = Set(defaults?.stringArray(forKey: isDemo ? "sample.hidden.v1" : "hidden.v1") ?? [])
  }
  static let personalFolders: Set<String> = [
    "Documents", "Downloads", "Desktop", "Music", "Pictures", "Movies",
  ]
  static let personalTypes: Set<String> = [
    "pdf", "txt", "md", "rtf", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "csv",
    "jpg", "jpeg", "png", "heic", "gif", "tiff", "webp", "mov", "mp4", "m4v", "mkv",
    "mp3", "m4a", "wav", "aac", "flac", "zip", "dmg", "pkg", "7z", "tar", "gz",
  ]
  static func personalPath(_ row: ItemRow, home: String) -> Bool {
    guard row.path.hasPrefix(home + "/"), !row.folder, !row.name.hasPrefix("."),
      personalTypes.contains(row.url.pathExtension.lowercased())
    else { return false }
    let parts = row.path.dropFirst(home.count + 1).components(separatedBy: "/")
    guard parts.count >= 2, personalFolders.contains(parts[0]) else { return false }
    let managed: Set<String> = [
      "library", "node_modules", "vendor", "deriveddata", "pods", "itunes", "music media",
      "media.localized", "garageband",
    ]
    return parts.dropLast().allSatisfy {
      !$0.isEmpty && !$0.hasPrefix(".") && !managed.contains($0.lowercased())
        && ![
          "app", "bundle", "framework", "photoslibrary", "musiclibrary", "photolibrary",
          "xcodeproj", "xcworkspace", "pkg", "pages", "numbers", "key", "rtfd",
        ].contains(($0 as NSString).pathExtension.lowercased())
    } && !row.path.lowercased().hasPrefix(home.lowercased() + "/music/music/")
  }

  static func personalFile(_ row: ItemRow, home: String) -> Bool {
    guard personalPath(row, home: home), row.access() == .local else { return false }
    var parent = row.url.deletingLastPathComponent()
    while parent.path != home {
      guard parent.path.hasPrefix(home + "/"),
        let flags = try? parent.resourceValues(forKeys: [
          .isPackageKey, .isHiddenKey, .isUbiquitousItemKey,
        ]),
        flags.isPackage == false, flags.isHidden == false, flags.isUbiquitousItem != true
      else { return false }
      parent.deleteLastPathComponent()
    }
    var file = stat()
    return lstat(row.path, &file) == 0 && file.st_mode & 0o111 == 0
      && file.st_flags & UInt32(UF_HIDDEN) == 0
  }

  static func allowed(_ row: ItemRow, home: String?, cache: Bool, isDemo: Bool = false) -> Bool {
    if isDemo {
      guard !row.folder, row.identity?.hasPrefix("0:") == true else { return false }
      if let state = row.sampleCloudState, state != "Local" { return false }
      if cache { return row.path.hasPrefix(DemoLibrary.mac + "/.npm/") }
      return personalPath(row, home: DemoLibrary.mac)
    }
    guard let home, !row.folder, row.identity != nil else { return false }
    if cache {
      guard row.path.hasPrefix(home + "/.npm/_cacache/content-v2/sha512/") else { return false }
    } else if row.path.hasPrefix(home + "/Library/Developer/Xcode/DerivedData/") {
      guard row.access() == .local, XcodeEvidence.verified(row, home: home) else { return false }
    } else {
      guard personalFile(row, home: home) else { return false }
    }
    guard row.access() == .local else { return false }
    var info = stat()
    guard lstat(row.path, &info) == 0, info.st_uid == getuid(), info.st_nlink == 1,
      info.st_flags & UInt32(UF_IMMUTABLE | SF_IMMUTABLE | UF_APPEND | SF_APPEND) == 0
    else { return false }
    if cache {
      let cutoff = Int(Date().timeIntervalSince1970) - 30 * 86400
      guard info.st_atimespec.tv_sec > 0, info.st_atimespec.tv_sec <= cutoff,
        info.st_mtimespec.tv_sec <= cutoff
      else { return false }
    }
    return true

  }
  func contains(_ row: ItemRow) -> Bool { items.contains { $0.id == row.key } }
  func hidden(_ row: ItemRow) -> Bool { excluded.contains(row.fingerprint) }
  mutating func restoreSuggestions() {
    excluded.removeAll()
    defaults?.removeObject(forKey: isDemo ? "sample.hidden.v1" : "hidden.v1")
  }
  mutating func hide(_ row: ItemRow, _ value: Bool) {
    if value { excluded.insert(row.fingerprint) } else { excluded.remove(row.fingerprint) }
    defaults?.set(Array(excluded), forKey: isDemo ? "sample.hidden.v1" : "hidden.v1")
  }
  var estimate: String {
    if !items.isEmpty && items.count == invalid.count { return "Review required" }
    return size(bytes) + (isDemo ? " to Demo Trash" : " to move to Trash")
  }
  var bytes: UInt64 { items.filter { !invalid.contains($0.id) }.reduce(0) { $0 + $1.row.bytes } }
  mutating func remove(_ id: String) {
    items.removeAll { $0.id == id }
    invalid.remove(id)
    checked = false
    if items.isEmpty { reviewing = false }
  }
  mutating func clear() {
    items = []
    invalid = []
    reviewing = false
    checked = false
    expanded = false
    showingExcluded = false
  }
  mutating func invalidate() {
    invalid = Set(items.map(\.id))
    checked = false
    reviewing = false
    showingExcluded = false
  }
  mutating func add(_ item: PlannedItem) {
    guard !contains(item.row), !items.contains(where: { $0.row.path == item.row.path }) else {
      return
    }
    guard
      !items.contains(where: { $0.keep?.path == item.row.path || $0.row.path == item.keep?.path })
    else { return }
    items.append(item)
    checked = false
  }
  mutating func validate() {
    for item in items where !Self.allowed(item.row, home: root, cache: item.cache, isDemo: isDemo) {
      invalid.insert(item.id)
    }
    for item in items {
      if let keep = item.keep, !Self.allowed(keep, home: root, cache: false, isDemo: isDemo) {
        invalid.insert(item.id)
      }
    }
    checked = invalid.isEmpty && !items.isEmpty && conflictingIDs.isEmpty
  }
}

extension Store {
  var canPlan: Bool {
    if isDemo && snapshot?.report.complete != true { return false }
    return !cleanup.running && index != nil && worker == nil && !restored && !stale
      && snapshot?.report.cancelled == false
  }
  var suggestions: [ItemRow] { snapshot?.report.suggestions ?? [] }
  var suggestionStatus: String {
    suggestions.isEmpty ? "No suggestions for this scan." : "All suggestions are hidden."
  }
  var suggestionLink: String? {
    guard offersSuggestions else { return nil }
    let count = suggestions.filter { !plan.hidden($0) }.count
    return count == 0 ? "Review hidden (\(suggestions.count))" : "View suggestions (\(count))"
  }
  var offersSuggestions: Bool { canPlan && !suggestions.isEmpty }
  var visibleSuggestions: Set<String> {
    guard canPlan else { return [] }
    let shown = suggestions.filter { !plan.hidden($0) }
    return Set(shown.prefix(plan.expanded ? shown.count : 2).map(\.key))
  }
  func retainedByPlan(_ row: ItemRow) -> Bool {
    plan.items.contains { $0.keep?.path == row.path }
  }
  func candidate(_ row: ItemRow) -> PlannedItem? {
    guard canPlan, !retainedByPlan(row),
      !plan.items.contains(where: { $0.row.path == row.path && $0.id != row.key })
    else { return nil }
    let cache = suggestions.contains { $0.key == row.key }
    guard Planning.allowed(row, home: plan.root, cache: cache, isDemo: isDemo) else { return nil }
    // Revalidate eligibility above before carrying the reviewed keeper into the inspector.
    let staged = plan.items.first { $0.id == row.key }
    return PlannedItem(row: row, cache: cache, keep: staged?.keep)
  }
  func lockReason(_ row: ItemRow) -> String {
    if retainedByPlan(row) { return "Your plan keeps this copy." }
    if !canPlan { return "Planning requires a current scan." }
    if plan.items.contains(where: { $0.row.path == row.path }) {
      return "Remove the unavailable selection from review before inspecting this file again."
    }
    if let home = isDemo ? DemoLibrary.mac : plan.root, row.path.hasPrefix(home + "/"),
      let folder = row.path.dropFirst(home.count + 1).split(separator: "/").first,
      Planning.personalFolders.contains(String(folder))
    {
      if !Planning.personalTypes.contains(row.url.pathExtension.lowercased()) {
        return "Inspection only · This file type isn’t supported for cleanup."
      }
      return
        "Inspection only · Choose a local file you own outside hidden folders, packages and managed libraries. Linked or executable files are protected."
    }
    if let group = snapshot?.report.artifacts?.first(where: {
      row.path.hasPrefix($0.path + "/") && $0.kind != "unknown"
    }) {
      if group.kind == "xcode" {
        return
          "Locked · Requires an old Xcode object or log with matching build records. Source, dependencies and recent builds stay locked."
      }
      return group.guidance
    }
    return "Inspection only · No verified cleanup rule for this file."
  }
  // Staging is reversible. Recheck eligibility when clicked and again before moving.
  var nextCacheBatch: [ItemRow] {
    Array(
      suggestions.lazy.filter { !self.plan.hidden($0) && !self.plan.contains($0) }
        .sorted { $0.bytes == $1.bytes ? $0.path < $1.path : $0.bytes > $1.bytes }.prefix(10))
  }
  func stageCacheBatch() {
    guard canPlan, !plan.reviewing, !cleanup.running else { return }
    let batch = nextCacheBatch
    let original = plan.items.count
    for row in batch {
      if let item = candidate(row), item.cache { plan.add(item) }
    }
    if plan.items.count - original < batch.count {
      message = "Some cache files changed or became unavailable. Review your plan and rescan."
    }
  }
  func chooseItem(_ row: ItemRow, _ value: Bool) {
    if !value {
      plan.remove(row.key)
      return
    }
    if let item = candidate(row) {
      plan.add(item)
    } else {
      message = "This item is unavailable. Rescan and inspect it again."
    }
  }
  func reviewPlan() {
    guard !plan.items.isEmpty else { return }
    if !canPlan { plan.invalidate() }
    plan.validate()
    plan.checked = false
    plan.reviewing = true
  }
}

struct SelectionControl: View {
  @ObservedObject var store: Store
  let row: ItemRow
  var body: some View {
    Toggle(
      "Include in cleanup",
      isOn: Binding(get: { store.plan.contains(row) }, set: { store.chooseItem(row, $0) })
    )
    .toggleStyle(.checkbox).accessibilityLabel("Include " + row.actionName + " in cleanup")
  }
}

// Restore AppKit's actual key target after dismissal, even when the user's
// keyboard preferences skip ordinary buttons in the Tab loop.
struct ReviewPlanButton: NSViewRepresentable {
  @ObservedObject var store: Store
  var title = "Review"
  final class Control: NSButton {
    weak var store: Store?
    override var acceptsFirstResponder: Bool { isEnabled }
    override func keyDown(with event: NSEvent) {
      guard window?.firstResponder === self, isEnabled, window?.attachedSheet == nil,
        event.keyCode == 49 || event.keyCode == 36,
        event.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty
      else {
        super.keyDown(with: event)
        return
      }
      if !event.isARepeat { performClick(nil) }
    }
    @objc func presentReview() {
      guard let store, isEnabled, !store.plan.reviewing, !store.cleanup.showing else { return }
      store.reviewPlan()
      if store.plan.reviewing { store.reviewOrigin = self }
    }
  }

  func makeNSView(context: Context) -> Control {
    let button = Control()
    button.bezelStyle = .rounded
    button.setButtonType(.momentaryPushIn)
    button.target = button
    button.action = #selector(Control.presentReview)
    return button
  }
  func updateNSView(_ button: Control, context: Context) {
    button.title = title
    button.store = store
    button.isEnabled = context.environment.isEnabled
    button.bezelColor = title == "Review" ? .controlAccentColor : nil
    button.invalidateIntrinsicContentSize()
  }
}

struct PlanTray: View {
  @ObservedObject var store: Store
  let visible: Set<String>
  var body: some View {
    if !store.plan.items.isEmpty {
      let hidden = store.plan.items.filter { !visible.contains($0.id) }.count
      HStack {
        VStack(alignment: .leading, spacing: 3) {
          Text("\(store.plan.items.count) selected · \(store.plan.estimate)")
            .fontWeight(.semibold)
          Text(
            (hidden == 0 ? "All selected items are visible" : "\(hidden) outside this view")
              + (store.plan.invalid.isEmpty ? "" : " · \(store.plan.invalid.count) unavailable")
              + " · Review required"
          ).font(
            .caption
          ).foregroundStyle(.secondary)
        }.accessibilityElement(children: .combine)
        Spacer()
        Button("Clear plan") { store.plan.clear() }.help("Clear plan").accessibilityLabel(
          "Clear plan")
        ReviewPlanButton(store: store).fixedSize().disabled(
          store.worker != nil)
      }.diskPanel()
    }
  }
}

struct PlanReview: View {
  @ObservedObject var store: Store
  @FocusState private var cancel: Bool
  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      let conflicts = store.plan.conflictingIDs
      Text("Review cleanup plan").font(.title.bold())
      Text("\(store.plan.items.count) selected · \(store.plan.estimate)").font(
        .title3.weight(.medium)
      ).monospacedDigit()
      Text(
        store.copyForMode(
          "Check the files below. Only these files will move to Trash after confirmation.",
          "Only sample items will move to Demo Trash. Your files stay untouched.")
      )
      .foregroundStyle(
        .secondary)
      if !conflicts.isEmpty {
        Label("Matching copies are both selected. Remove one from the plan to keep it.",
          systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
          .fixedSize(horizontal: false, vertical: true)
      }
      ScrollView {
        LazyVStack(alignment: .leading, spacing: DiskStyle.inset) {
          if conflicts.isEmpty && store.plan.items.count > 1 {
            Text(store.plan.comparisonRan
              ? "Only matches found in this scan are flagged. Some files may be unexamined."
              : "No duplicate comparison for this scan. Check that you’re keeping the copies you need.")
              .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
          }
          ForEach(store.plan.items) { item in
            VStack(alignment: .leading, spacing: 6) {
              HStack {
                Text(item.row.planName).fontWeight(.semibold).lineLimit(1).truncationMode(.middle)
                Spacer()
                Text(size(item.row.bytes)).monospacedDigit()
                Button("Remove from plan") { store.plan.remove(item.id) }.accessibilityLabel(
                  "Remove from plan, " + item.row.actionName)
              }
              if conflicts.contains(item.id) {
                Label("Matching copy selected", systemImage: "doc.on.doc").foregroundStyle(.orange)
              } else {
                Text(item.risk).foregroundStyle(.secondary)
              }
              Text(item.row.path).font(.body).textSelection(.enabled).fixedSize(
                horizontal: false, vertical: true)
              if let keep = item.keep {
                Label("Keep · " + keep.path, systemImage: "lock").textSelection(.enabled)
              }
              if item.cache && store.plan.hidden(item.row) { Text("Hidden from suggestions") }
              if store.plan.invalid.contains(item.id) {
                Label(
                  "Unavailable · Remove this item and inspect it again in a current scan.",
                  systemImage: "exclamationmark.triangle"
                ).foregroundStyle(.orange)
              }
            }
            Divider()
          }
        }
      }
      Text(
        store.isDemo
          ? "Simulation only. No disk space will be freed."
          : "Moving files to Trash does not guarantee more free space."
      ).font(.callout).foregroundStyle(.secondary)
      if store.plan.checked {
        Label("Checks passed. No files changed.", systemImage: "checkmark.circle").foregroundStyle(
          .green)
      }
      HStack {
        Spacer()
        Button("Cancel") { store.plan.reviewing = false }.keyboardShortcut(.cancelAction).focused(
          $cancel)
        if store.plan.checked {
          Button(store.copyForMode("Move to Trash", "Simulate Move to Trash"), role: .destructive) {
            store.confirmMove()
          }
        } else {
          Button("Check plan") { store.plan.validate() }.disabled(
            !conflicts.isEmpty || !store.plan.invalid.isEmpty || !store.canPlan)
        }
      }
    }.padding(DiskStyle.page).frame(width: 610, height: 430).defaultFocus($cancel, true).task {
      await Task.yield()
      cancel = true
    }
  }
}

struct SuggestionList: View {
  @ObservedObject var store: Store
  let excluded: Bool
  @Binding var expanded: Bool
  var body: some View {
    let shown = store.suggestions.filter { store.plan.hidden($0) == excluded }
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Label(
          excluded ? "Hidden suggestions" : "Suggestions",
          systemImage: excluded ? "eye.slash" : "lightbulb"
        ).font(.headline)
        Spacer()
        if shown.count > 1 {
          Text(size(shown.reduce(0) { $0 + $1.bytes }) + " in suggestions").foregroundStyle(
            .secondary)
        }
        if !excluded && store.suggestions.count > shown.count {
          Button("Review hidden (\(store.suggestions.count-shown.count))") {
            store.plan.showingExcluded = true
          }
        }
      }
      if !excluded && shown.count > 2 {
        let batch = store.nextCacheBatch
        if !batch.isEmpty {
          Button("Add largest \(batch.count) to plan (\(size(batch.reduce(0) { $0 + $1.bytes })))")
          {
            store.stageCacheBatch()
          }.help(
            "Stage unselected npm cache entries. Review and remove individual files before moving anything."
          )
          Text("Only inactive npm cache entries. You can remove individual files in Review.")
            .font(.callout).foregroundStyle(.secondary)
        }
      }
      if shown.isEmpty {
        Text(
          excluded
            ? "No hidden suggestions in this scan."
            : store.suggestionStatus
        ).foregroundStyle(.secondary)
      } else {
        ForEach(expanded || excluded ? shown : Array(shown.prefix(2))) { row in
          VStack(alignment: .leading, spacing: 9) {
            HStack {
              Image(systemName: "shippingbox").foregroundStyle(.secondary)
              Text(row.planName).font(.headline)
              Spacer()
              Text(size(row.bytes)).font(.headline).monospacedDigit()
            }
            Text(
              "No recorded access or changes in 30 days. npm may need to download this file again, which requires an internet connection."
            )
            .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            DisclosureGroup {
              VStack(alignment: .leading, spacing: 5) {
                Text("Modified " + row.date).foregroundStyle(.secondary)
                Text(row.path).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
              }.font(.caption).frame(maxWidth: .infinity, alignment: .leading)
            } label: {
              Text("File details").accessibilityLabel("File details for " + row.actionName)
            }
            HStack {
              if !excluded { SelectionControl(store: store, row: row) }
              Spacer()
              Button(excluded ? "Restore suggestion" : "Hide") { store.plan.hide(row, !excluded) }
                .buttonStyle(.link).accessibilityLabel(
                  (excluded ? "Restore suggestion for " : "Hide ") + row.actionName)
            }
          }.diskPanel()
        }
        if !excluded && shown.count > 2 {
          Button(expanded ? "Show fewer" : "Show all \(shown.count) suggestions") {
            expanded.toggle()
          }
        }
      }
    }
  }
}
