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
  var id: String { row.key }
  var risk: String {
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
      return "Downloaded archive or installer · Keep a copy if you cannot download it again."
    }
    return "Personal document · This may be your only copy."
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
  let isDemo: Bool
  init(home: String?, defaults: UserDefaults?, isDemo: Bool = false) {
    self.isDemo = isDemo
    root = home
    self.defaults = defaults
    excluded = Set(defaults?.stringArray(forKey: isDemo ? "sample.hidden.v1" : "hidden.v1") ?? [])
  }
  static func allowed(_ row: ItemRow, home: String?, cache: Bool, isDemo: Bool = false) -> Bool {
    if isDemo {
      guard !row.folder, row.identity?.hasPrefix("0:") == true else { return false }
      if cache { return row.path.hasPrefix(DemoLibrary.mac + "/.npm/") }
      return row.url.deletingLastPathComponent().path == DemoLibrary.downloads
        && ["pdf", "txt", "dmg", "zip"].contains(row.url.pathExtension)
    }
    guard let home, !row.folder, row.identity != nil else { return false }
    if cache {
      guard row.path.hasPrefix(home + "/.npm/_cacache/content-v2/sha512/") else { return false }
    } else if row.path.hasPrefix(home + "/Library/Developer/Xcode/DerivedData/") {
      guard row.access() == .local, XcodeEvidence.verified(row, home: home) else { return false }
    } else {
      guard row.url.deletingLastPathComponent().path == home + "/Downloads",
        !row.name.hasPrefix("."),
        ["pdf", "txt", "md", "dmg", "pkg", "zip"].contains(row.url.pathExtension.lowercased())
      else { return false }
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
    items.append(item)
    checked = false
  }
  mutating func validate() {
    for item in items where !Self.allowed(item.row, home: root, cache: item.cache, isDemo: isDemo) {
      invalid.insert(item.id)
    }
    checked = invalid.isEmpty && !items.isEmpty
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
  func candidate(_ row: ItemRow) -> PlannedItem? {
    guard canPlan, !plan.items.contains(where: { $0.row.path == row.path && $0.id != row.key })
    else { return nil }
    let cache = suggestions.contains { $0.key == row.key }
    guard Planning.allowed(row, home: plan.root, cache: cache, isDemo: isDemo) else { return nil }
    return PlannedItem(row: row, cache: cache)
  }
  func lockReason(_ row: ItemRow) -> String {
    if !canPlan { return "Planning requires a current scan." }
    if plan.items.contains(where: { $0.row.path == row.path }) {
      return "Remove the unavailable selection from review before inspecting this file again."
    }
    if row.url.deletingLastPathComponent().path == (plan.root ?? "") + "/Downloads" {
      return "Inspection only · Requires a supported, local, unlinked file you own."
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
      "Include in plan",
      isOn: Binding(get: { store.plan.contains(row) }, set: { store.chooseItem(row, $0) })
    )
    .toggleStyle(.checkbox).accessibilityLabel("Include " + row.actionName + " in plan")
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
          Text("\(hidden) hidden · \(store.plan.invalid.count) unavailable · Review required").font(
            .caption
          ).foregroundStyle(.secondary)
        }.accessibilityElement(children: .combine)
        Spacer()
        Button("Clear") { store.plan.clear() }
        Button("Review") { store.reviewPlan() }.buttonStyle(.borderedProminent).disabled(
          store.worker != nil)
      }.padding(12).background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
    }
  }
}

struct PlanReview: View {
  @ObservedObject var store: Store
  @FocusState private var cancel: Bool
  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      Text("Review cleanup plan").font(.title.bold())
      Text(
        store.copyForMode(
          "Check the files below. Only these files will move to Trash after confirmation.",
          "Only sample items will move to Demo Trash. Your files stay untouched.")
      )
      .foregroundStyle(
        .secondary)
      ScrollView {
        LazyVStack(alignment: .leading, spacing: 12) {
          ForEach(store.plan.items) { item in
            VStack(alignment: .leading, spacing: 6) {
              HStack {
                Text(item.row.planName).fontWeight(.semibold).lineLimit(1).truncationMode(.middle)
                Spacer()
                Text(size(item.row.bytes)).monospacedDigit()
                Button("Remove from plan") { store.plan.remove(item.id) }.accessibilityLabel(
                  "Remove " + item.row.actionName + " from plan")
              }
              Text(item.row.path).font(.callout).textSelection(.enabled).fixedSize(
                horizontal: false, vertical: true)
              Text(item.risk).foregroundStyle(.secondary)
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
        Text("\(store.plan.items.count) selected · \(store.plan.estimate)").fontWeight(
          .medium)
        Spacer()
        Button("Cancel") { store.plan.reviewing = false }.keyboardShortcut(.cancelAction).focused(
          $cancel)
        if store.plan.checked {
          Button(store.copyForMode("Move to Trash", "Simulate Move to Trash"), role: .destructive) {
            store.confirmMove()
          }
        } else {
          Button("Check plan") { store.plan.validate() }.disabled(
            !store.plan.invalid.isEmpty || !store.canPlan)
        }
      }
    }.padding(22).frame(width: 610, height: 430).defaultFocus($cancel, true).task {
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
          }.padding(12).background(.quaternary, in: RoundedRectangle(cornerRadius: 10))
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
