import Charts
import SwiftUI

func size(_ bytes: UInt64) -> String {
  if bytes == 0 { return "0 B" }
  return ByteCountFormatter.string(fromByteCount: Int64(clamping: bytes), countStyle: .decimal)
}
func exactBytes(_ count: UInt64) -> String {
  count == 1 ? "1 byte" : "\(count.formatted()) bytes"
}
func skippedSummary(shown: Int, total: Int) -> String {
  total == 1
    ? "Showing 1 skipped location"
    : "Showing \(shown.formatted()) of \(total.formatted()) locations"
}
func exclusionCount(_ count: Int) -> String {
  count == 1 ? "1 hidden entry" : "\(count) hidden entries"
}
func fileCount(_ count: UInt64) -> String {
  count == 1 ? "1 file" : "\(count.formatted()) files"
}
struct Slice: Identifiable {
  let id: String
  let group: GroupSize
  var symbol: String {
    switch id {
    case "Documents": return "doc.text"
    case "Developer": return "chevron.left.forwardslash.chevron.right"
    case "Applications": return "square.grid.2x2"
    case "AI models": return "cube"
    case "Caches": return "internaldrive"
    case "Photos & video": return "photo"
    case "Archives & installers": return "archivebox"
    default: return "folder"
    }
  }
  var color: Color {
    switch id {
    case "Documents": return .orange
    case "Developer": return .blue
    case "Applications": return .purple
    case "AI models": return .teal
    case "Caches": return .indigo
    case "Photos & video": return .pink
    case "Archives & installers": return .green
    default: return .gray
    }
  }
}
extension Report {
  var slices: [Slice] {
    categories.map { Slice(id: $0.key, group: $0.value) }.sorted {
      if $0.group.bytes == $1.group.bytes { return $0.id < $1.id }
      return $0.group.bytes > $1.group.bytes
    }
  }
  // SectorMark starts at twelve o'clock and proceeds clockwise.
  func ringCategory(_ point: CGPoint) -> String? {
    let radiusLimit = DiskStyle.ring / 2
    let x = point.x - radiusLimit
    let y = point.y - radiusLimit
    let radius = hypot(x, y)
    guard radius >= radiusLimit * 0.73, radius <= radiusLimit else { return nil }
    let turn = atan2(x, -y) / (2 * .pi)
    return category(at: Double(turn < 0 ? turn + 1 : turn) * Double(bytes))
  }
  func category(at angle: Double) -> String? {
    var edge = 0.0
    for item in slices {
      edge += Double(item.group.bytes)
      if angle < edge { return item.id }
    }
    return nil
  }
}
func examinedCount(_ count: UInt64) -> String {
  count == 1 ? "1 entry examined" : "\(count.formatted()) entries examined"
}

private struct ScanCounter: View {
  @ObservedObject var progress: ScanProgress
  var body: some View {
    Text(examinedCount(progress.visited)).monospacedDigit()
  }
}

// A detail remains mounted briefly when returning to Overview. Route shortcuts
// during the transition as well as between categories, without touching History.
private struct CategoryShortcuts: NSViewRepresentable {
  let store: Store
  let outgoing: String

  final class Bridge: NSView {
    weak var store: Store?
    var outgoing = ""

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
      guard let store, let window, event.window === window,
        window.attachedSheet == nil, event.type == .keyDown,
        event.modifierFlags.intersection([.command, .control, .option, .shift]) == .command,
        let key = event.charactersIgnoringModifiers, key.count == 1, let number = Int(key),
        let slices = store.snapshot?.report.slices, (1...9).contains(number),
        number <= slices.count,
        slices.contains(where: { $0.id == outgoing }),
        store.selected == nil
          || (window.isKeyWindow && slices.contains(where: { $0.id == store.selected }))
      else { return super.performKeyEquivalent(with: event) }
      let name = slices[number - 1].id
      if name == outgoing {
        // The original field editor and its selection are still mounted.
        store.selected = name
      } else {
        store.openCategory(name, window: window)
      }
      return true
    }
  }
  func makeNSView(context: Context) -> Bridge { Bridge() }
  func updateNSView(_ view: Bridge, context: Context) {
    view.store = store
    view.outgoing = outgoing
  }
}

struct Content: View {
  @State private var tool = 0
  private func openTool(_ index: Int) {
    tool = index
    store.toolsOpen = true
  }
  @ObservedObject var store: Store
  var body: some View {
    Group {
      if !store.started {
        VStack(spacing: 20) {
          Image(systemName: "folder.badge.gearshape").font(.system(size: 60)).foregroundStyle(
            Color.accentColor)
          if store.isDemo { DemoMenu(store: store) }
          Text(store.copyForMode("Where’s my space going?", "Explore a sample Mac")).font(
            .largeTitle.bold())
          if let summary = store.volumeSummary { Text(summary).monospacedDigit() }
          VStack(alignment: .leading, spacing: DiskStyle.inset) {
            Label(
              store.copyForMode(
                "Names and sizes stay on this Mac.", "Only sample files are scanned."),
              systemImage: "lock")
            Label("Read-only scan. Stop at any time.", systemImage: "hand.raised")
            Label("Protected locations may be skipped.", systemImage: "folder")
          }.diskPanel(inset: DiskStyle.page)
          LaunchAction(title: store.copyForMode("Scan my Mac…", "Scan sample Mac")) {
            store.scanMac()
          }
          Text(
            store.copyForMode(
              "Choose your startup disk or specific folders. You can manage access in Settings.",
              "Demo Mode uses fictional files. Moves and previews are simulated.")
          ).font(
            .callout
          ).foregroundStyle(.secondary)
          Button(store.copyForMode("Choose specific folders…", "Scan sample Downloads")) {
            store.choose()
          }
        }.padding(30).frame(maxWidth: .infinity, maxHeight: .infinity)
      } else {
        NavigationSplitView {
          StorageSidebar(store: store)
            .navigationSplitViewColumnWidth(min: 185, ideal: DiskStyle.sidebar, max: 285)
        } detail: {
          VStack(alignment: .leading, spacing: DiskStyle.inset) {
            HStack {
              if let selected = store.selected {
                Button {
                  store.selected = nil
                } label: {
                  Label("Overview", systemImage: "chevron.left")
                }.keyboardShortcut("[")
                Text(selected).font(.title2.bold())
              } else {
                VStack(alignment: .leading, spacing: 2) {
                  Text("Overview").font(.largeTitle.bold())
                  if !store.locations.isEmpty {
                    Text("Scan scope · \(store.scopeLabel)").lineLimit(1).truncationMode(.middle)
                      .foregroundStyle(.secondary)
                  }
                }
              }
              Spacer()
              if !store.cleanup.records.isEmpty {
                Button("Receipt") { store.cleanup.showing = true }
              }
              if store.worker != nil {
                Button("Stop scan") { store.stop() }.keyboardShortcut(.cancelAction)
              } else {
                Button {
                  store.scan()
                } label: {
                  if store.snapshot == nil {
                    Text("Start scan")
                  } else {
                    Label("Rescan", systemImage: "arrow.clockwise").labelStyle(.iconOnly).help(
                      "Rescan (⌘R)")
                  }
                }
                .buttonStyle(.bordered).keyboardShortcut("r").disabled(
                  store.locations.isEmpty)
              }
            }
            if !store.expired.isEmpty {
              SettingsLink {
                Label("Review expired access in Settings", systemImage: "exclamationmark.triangle")
              }
            }
            if store.worker != nil {
              HStack {
                ProgressView().controlSize(.small)
                Text(store.snapshot == nil ? "Scanning…" : "Refreshing · Previous results shown")
                Spacer()
                ScanCounter(progress: store.progress)
              }
            }
            if let report = store.snapshot?.report, report.skipped > 0 {
              Button {
                store.reviewing = true
              } label: {
                HStack {
                  Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
                  Text(
                    report.skipped == 1
                      ? "1 location skipped" : "\(report.skipped) locations skipped"
                  ).fontWeight(.medium)
                  Spacer()
                  Text("Review access").foregroundStyle(Color.accentColor)
                  Image(systemName: "chevron.right")
                }.padding(11).background(
                  .orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 9))
              }.buttonStyle(.plain)
            }
            if !store.message.isEmpty {
              Text(store.message).font(.callout).lineLimit(3).help(store.message)
            } else if store.snapshot?.report.usersSkipped == true {
              Text("Users couldn’t be listed. Use Add folders to include specific locations.").font(
                .callout)
            }
            if store.selected == "History" {
              HistoryView(store: store)
            } else if let name = store.selected, let index = store.index {
              if let page = ArtifactPage(rawValue: name) {
                // Bound the detail pane independently of expanded path text.
                GeometryReader { area in
                  VStack(alignment: .leading, spacing: 10) {
                    ArtifactBrowser(store: store, page: page, index: index).id(name)
                  }.frame(width: area.size.width, height: area.size.height, alignment: .topLeading)
                }
              } else {
                GeometryReader { area in
                  ExplorerView(store: store, model: store.session(for: name), index: index)
                    .frame(width: area.size.width, height: area.size.height, alignment: .topLeading)
                }.id(name)
              }
            } else {
              ScrollViewReader { proxy in
                ScrollView {
                  if let name = store.selected, let snap = store.snapshot {
                    Breakdown(name: name, snap: snap, restored: store.restored)
                  } else {
                    VStack(alignment: .leading, spacing: DiskStyle.gap) {
                      if let v = store.capacityNow, v.total > 0 {
                        HStack {
                          Label("Startup disk", systemImage: "internaldrive").font(.headline)
                          Spacer()
                          Text(
                            "\(size(v.free)) available"
                              + (v.free < 10_000_000_000 ? " · Low space" : "")
                          ).font(.title3.bold()).monospacedDigit()
                        }
                        ProgressView(value: Double(v.total - v.free), total: Double(v.total))
                          .accessibilityLabel("Used storage")
                        Text("\(size(v.total-v.free)) used of \(size(v.total))").foregroundStyle(
                          .secondary)
                      } else {
                        Text("Volume capacity unavailable")
                      }
                      Divider()
                      if let snap = store.snapshot {
                        if store.canPlan {
                          HStack(spacing: DiskStyle.gap) {
                            Button("Storage map", systemImage: "square.grid.2x2") { openTool(0) }
                            Button("Large files", systemImage: "doc") { openTool(1) }
                            Button("Duplicates", systemImage: "doc.on.doc") { openTool(2) }
                          }
                        }
                        Overview(
                          snap: snap, refreshing: store.worker != nil, stale: store.stale,
                          restored: store.restored,
                          selected: $store.selected,
                          openCategory: { store.openCategory($0, window: NSApp.keyWindow) },
                          suggestionLink: store.suggestionLink,
                          revealSuggestions: { proxy.scrollTo("suggestions", anchor: .top) })
                        if store.offersSuggestions {
                          Divider()
                          SuggestionList(
                            store: store, excluded: false, expanded: $store.plan.expanded
                          ).id("suggestions")
                        } else if store.isDemo && snap.report.complete && snap.report.files == 0
                          && store.worker == nil
                        {
                          Button("Scan sample Mac") { store.scanMac() }
                        }

                      } else {
                        Label("Storage by category", systemImage: "chart.pie").font(.title2.bold())
                        Text(
                          store.worker != nil
                            ? "Results will appear here when the scan finishes."
                            : store.locations.isEmpty
                              ? "Choose Scan my Mac or Add folders to see what takes up space."
                              : "Start a scan to compare categories and inspect the largest folders."
                        ).foregroundStyle(.secondary)
                        if store.locations.isEmpty && store.worker == nil {
                          HStack {
                            Button(store.copyForMode("Scan my Mac…", "Scan sample Mac")) {
                              store.scanMac()
                            }.scanAction()
                            Button(store.copyForMode("Add folders…", "Sample Downloads")) {
                              store.choose()
                            }
                          }
                        }
                        Label(
                          "Read-only scan · Protected locations may be skipped", systemImage: "lock"
                        )
                        .font(.callout)
                      }
                    }.padding(4).padding(.bottom, 12).frame(
                      maxWidth: .infinity, alignment: .leading)
                  }
                }
              }.id(store.selected ?? "overview")
              PlanTray(store: store, visible: store.visibleSuggestions)
            }
          }.padding(DiskStyle.page).frame(
            maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading
          )
          .sheet(isPresented: $store.toolsOpen) { StorageTools(store: store, initialTab: tool) }
          .sheet(
            isPresented: Binding(
              get: { store.cleanup.showing || store.plan.reviewing },
              set: { showing in
                if !showing && !store.cleanup.running {
                  store.cleanup.showing = false
                  store.plan.reviewing = false
                }
              }), onDismiss: { store.restoreReviewFocus() }
          ) { CleanupSheet(store: store) }
          .sheet(isPresented: $store.plan.showingExcluded) {
            VStack {
              ScrollView {
                SuggestionList(store: store, excluded: true, expanded: .constant(true))
              }
              Button("Done") { store.plan.showingExcluded = false }.keyboardShortcut(
                .cancelAction)
            }.padding(20).frame(width: 540, height: 340)
          }
          .sheet(isPresented: $store.reviewing) {
            if let report = store.snapshot?.report {
              AccessReview(report: report, canAdd: store.worker == nil, isDemo: store.isDemo) {
                store.reviewing = false
                DispatchQueue.main.async {
                  if store.isDemo { store.scanMac() } else { store.choose() }
                }
              }
            }
          }
        }
      }
    }.frame(minWidth: 760, minHeight: 520)
      .background {
        if let outgoing = store.selected {
          CategoryShortcuts(store: store, outgoing: outgoing).accessibilityHidden(true)
        }
      }
      .onChange(of: store.plan.items.count) {
        let count = store.plan.items.count
        AccessibilityNotification.Announcement(
          count == 0 ? "Plan cleared" : "\(count) selected, \(store.plan.estimate)"
        ).post()
      }
  }
}

struct Overview: View {
  let snap: Snapshot
  let refreshing: Bool
  let stale: Bool
  let restored: Bool
  @Binding var selected: String?
  let openCategory: (String) -> Void
  var suggestionLink: String? = nil
  var revealSuggestions: () -> Void = {}
  var body: some View {
    let r = snap.report
    VStack(alignment: .leading, spacing: DiskStyle.inset) {
      HStack(spacing: DiskStyle.inset) {
        if r.bytes > 0 {
          Chart(r.slices) { s in
            SectorMark(
              angle: .value("Bytes", Double(s.group.bytes)), innerRadius: .ratio(0.73),
              angularInset: 1
            ).foregroundStyle(s.color).opacity(selected == nil || selected == s.id ? 1 : 0.45)
          }.frame(width: DiskStyle.ring, height: DiskStyle.ring)
            .overlay {
              Color.clear.contentShape(Rectangle()).onTapGesture { point in
                if let category = r.ringCategory(point) { selected = category }
              }
              VStack {
                Text(size(r.bytes)).font(.headline)
                Text("Scanned").font(.caption).foregroundStyle(.secondary)
              }.allowsHitTesting(false)
            }
            .accessibilityHidden(true)
        }
        VStack(alignment: .leading, spacing: DiskStyle.gap) {
          Text(
            refreshing
              ? "Previous scan"
              : stale
                ? "Stale results"
                : restored ? "Saved summary" : (r.complete ? "Scan complete" : "Partial results")
          ).font(
            .title2.bold())
          if r.files == 0 {
            Text(r.complete ? "No files found in the selected folders." : "Scanned size unknown")
          } else {
            Text("\(size(r.bytes)) in \(fileCount(r.files))")
            if let largest = r.slices.first {
              Text("Largest · \(largest.id) · \(size(largest.group.bytes))").font(.headline)
                .monospacedDigit()
            }
          }
          Text(snap.date.formatted(date: .abbreviated, time: .standard)).font(.caption)
          Text(
            "Categories cover readable files only."
          ).font(.callout)
            .foregroundStyle(.secondary)
          if let suggestionLink {
            Button(action: revealSuggestions) {
              Label(suggestionLink, systemImage: "lightbulb")
            }.buttonStyle(.link)
          }
          if r.links > 0 { Text("\(r.links) symbolic links excluded").font(.caption) }
        }
      }
      if restored {
        Text("Rescan to inspect folders and applications.").foregroundStyle(.secondary)
      }
      if !r.slices.isEmpty { Text("Storage by category").font(.headline) }
      ForEach(Array(r.slices.enumerated()), id: \.element.id) { index, s in
        Button {
          openCategory(s.id)
        } label: {
          HStack {
            Image(systemName: s.symbol).foregroundStyle(s.color).frame(width: 20)
            Text(s.id)
            Spacer()
            ShareBar(bytes: s.group.bytes, total: r.bytes, tint: s.color).frame(maxWidth: 86)
            Text(s.id == "Applications" ? "" : fileCount(s.group.files))
              .monospacedDigit().foregroundStyle(.secondary)
              .frame(width: 116, alignment: .trailing)
            Text(size(s.group.bytes)).monospacedDigit().frame(
              minWidth: DiskStyle.sizeColumn, alignment: .trailing)
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
          }
          .padding(8).background(
            selected == s.id ? Color.accentColor.opacity(0.1) : .clear,
            in: RoundedRectangle(cornerRadius: 7)
          ).contentShape(Rectangle())
        }.buttonStyle(.plain)
          .keyboardShortcut(KeyEquivalent(String(index + 1).first!))
          .accessibilityLabel(Text(s.id))
          .accessibilityValue(
            Text(
              s.id == "Applications"
                ? size(s.group.bytes) : "\(fileCount(s.group.files)), \(size(s.group.bytes))")
          )
          .accessibilityAddTraits(selected == s.id ? .isSelected : [])
          .help("Inspect \(s.id) (⌘\(index + 1))")
      }
    }.padding(4)
  }
}

struct Breakdown: View {
  let name: String
  let snap: Snapshot
  let restored: Bool
  var body: some View {
    let rows = snap.report.breakdown[name] ?? []
    let group = snap.report.categories[name]
    LazyVStack(alignment: .leading, spacing: DiskStyle.inset) {
      if let group {
        Text("\(size(group.bytes)) · \(fileCount(group.files))").font(.headline)
        Text(snap.date.formatted(date: .abbreviated, time: .standard)).font(.caption)
          .foregroundStyle(.secondary)
        if restored {
          Text("Only totals are saved. Rescan to inspect locations.")
        } else {
          Text(
            name == "Applications" ? "Application bundles by size" : "Containing folders by size"
          ).font(.title3.bold())
          Text("Only files in this category count toward each size.").foregroundStyle(.secondary)
          ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
            Divider()
            HStack {
              Image(systemName: name == "Applications" ? "app" : "folder").foregroundStyle(
                Color.accentColor)
              Text(URL(fileURLWithPath: row.path).lastPathComponent).bold().lineLimit(1)
                .truncationMode(.middle)
              Spacer()
              Text(fileCount(row.size.files)).foregroundStyle(.secondary)
              Text(size(row.size.bytes)).monospacedDigit().frame(
                minWidth: DiskStyle.sizeColumn, alignment: .trailing)
            }
            Text(row.path).textSelection(.enabled).font(.callout).foregroundStyle(.secondary)
              .fixedSize(horizontal: false, vertical: true)
          }
          let shown = rows.reduce(UInt64(0)) { $0 + $1.size.files }
          if shown < group.files {
            let bytes = rows.reduce(UInt64(0)) { $0 + $1.size.bytes }
            Text(
              "Remaining locations · \(fileCount(group.files - shown)) · \(size(group.bytes - bytes))"
            )
          }
        }
      }
    }.padding(4).padding(.bottom, 12).frame(maxWidth: .infinity, alignment: .leading)
  }
}

struct AccessReview: View {
  @Environment(\.dismiss) var dismiss
  let report: Report
  let canAdd: Bool
  var isDemo = false
  let add: () -> Void
  var body: some View {
    VStack(alignment: .leading, spacing: DiskStyle.inset) {
      Text("Review access").font(.title.bold())
      Text(
        isDemo
          ? "Simulated access limits. Retry with full sample coverage. No permissions are requested."
          : "Skipped sizes are unknown. Grant specific folders to include them. Some locations stay protected."
      )
      ForEach(report.reasons.keys.sorted(), id: \.self) { key in
        HStack {
          Text(key)
          Spacer()
          Text("\(report.reasons[key] ?? 0)").monospacedDigit()
        }
      }
      Divider()
      Text(
        report.issues.isEmpty
          ? "Rescan to see current paths."
          : skippedSummary(shown: report.issues.count, total: report.skipped)
      ).font(.headline)
      ScrollView {
        VStack(alignment: .leading, spacing: 10) {
          ForEach(Array(report.issues.enumerated()), id: \.offset) { _, issue in
            Text(issue).textSelection(.enabled)
          }
        }.frame(maxWidth: .infinity, alignment: .leading)
      }
      HStack {
        Button(isDemo ? "Retry sample scan" : "Add folders and scan…", action: add).disabled(
          !canAdd)
        Spacer()
        Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
      }
    }.padding(24).frame(width: 540, height: 450)
  }
}

struct StorageSidebar: View {
  @ObservedObject var store: Store

  private var selection: Binding<String?> {
    Binding(
      get: { store.selected ?? "Overview" },
      set: { item in
        guard let item else { return }
        store.selected = item == "Overview" ? nil : item
      })
  }

  var body: some View {
    VStack(spacing: 0) {
      if store.isDemo {
        DemoMenu(store: store).padding(.horizontal, DiskStyle.inset).padding(.top, DiskStyle.gap)
          .help("Demo Mode · Sample data only")
      }
      List(selection: selection) {
        Label("Overview", systemImage: "chart.pie").tag("Overview")
        Label("History", systemImage: "clock.arrow.circlepath").tag("History")
        if store.index != nil {
          Section("Investigate") {
            ForEach(ArtifactPage.allCases, id: \.rawValue) { page in
              Label(page.rawValue, systemImage: page.symbol).tag(page.rawValue)
            }
          }
        }
        if let slices = store.snapshot?.report.slices, !slices.isEmpty {
          Section("Storage") {
            ForEach(slices) { slice in
              Label {
                Text(slice.id).lineLimit(1)
              } icon: {
                Image(systemName: slice.symbol).foregroundStyle(slice.color)
              }
              .tag(slice.id)
              .help("\(slice.id) · \(size(slice.group.bytes))")
            }
          }
        }
      }.listStyle(.sidebar)
      VStack(alignment: .leading, spacing: DiskStyle.inset) {
        Divider()
        HStack(spacing: 10) {
          Image(systemName: "internaldrive").font(.title2)
          VStack(alignment: .leading, spacing: 3) {
            Text(store.diskName).font(.headline).lineLimit(1)
            if let volume = store.capacityNow {
              Text("\(size(volume.free)) available").font(.caption).foregroundStyle(.secondary)
            }
          }
        }
        Divider()
        SettingsLink {
          Label("Settings", systemImage: "gearshape").frame(
            maxWidth: .infinity, alignment: .leading
          ).contentShape(Rectangle())
        }.buttonStyle(.plain).help("Storage Access and preferences (⌘,)")
      }.padding(.horizontal, 16).padding(.bottom, 16)
    }
  }
}

struct StorageSettings: View {
  @ObservedObject var store: Store
  var body: some View {
    Form {
      Section(store.copyForMode("Storage Access", "Demo Mode · Sample locations")) {
        if store.worker != nil {
          Label("Scan in progress. Stop the scan to change locations.", systemImage: "info.circle")
        }
        HStack {
          if !store.hasStartup {
            Button(store.copyForMode("Scan my Mac…", "Scan sample Mac")) { store.scanMac() }
          }
          Button(store.copyForMode("Add folders…", "Sample Downloads")) { store.choose() }
        }.disabled(store.worker != nil || store.cleanup.running)
        if store.locations.isEmpty && store.expired.isEmpty { Text("No locations selected.") }
        ForEach(store.locations) { location in
          HStack {
            Image(systemName: location.id == "/" ? "internaldrive" : "folder").accessibilityHidden(
              true)
            VStack(alignment: .leading) {
              Text(location.id == "/" ? store.diskName : location.url.lastPathComponent).bold()
              if location.id != "/" {
                Text(location.id).lineLimit(2).truncationMode(.middle).font(.caption)
                  .foregroundStyle(.secondary).help(location.id)
              }
              if store.temporary(location.id) { Text("This session only").font(.caption) }
            }
            Spacer()
            Button("Remove") { store.remove(location.id) }
              .accessibilityLabel(
                "Remove access to " + (location.id == "/" ? store.diskName : location.id)
              )
              .help("Forget access and clear the scan summary. Files stay untouched.")
              .disabled(store.worker != nil || store.cleanup.running)
          }
        }
        ForEach(store.expired, id: \.self) { path in
          VStack(alignment: .leading) {
            Text(path == "/" ? store.diskName : path).lineLimit(2).truncationMode(.middle)
            Text("Access expired").foregroundStyle(.secondary)
            HStack {
              Button("Reconnect and scan…") { store.choose(replacing: path) }
              Button("Forget") { store.remove(path) }
            }.disabled(store.worker != nil || store.cleanup.running)
          }
        }
        Text(
          store.copyForMode(
            "Adding access starts a read-only scan. Removing a location clears results and leaves files untouched.",
            "Switching samples replaces the current scope. Only demo settings and sample data are stored."
          )
        ).font(.callout).foregroundStyle(.secondary)
      }
      Section("Appearance") {
        Picker("Appearance", selection: $store.appearance) {
          ForEach(Appearance.allCases, id: \.self) { Text($0.rawValue).tag($0) }
        }.pickerStyle(.segmented)
      }
      Section("Local history") {
        Toggle("Keep scan history", isOn: $store.history.enabled)
        Text(
          "Save category totals from complete manual scans for up to 90 days. Turning this off stops new entries. Existing entries expire or can be erased below."
        ).font(.callout).foregroundStyle(.secondary)
        HStack {
          Text(
            store.history.points.count == 1
              ? "1 saved scan across all locations"
              : "\(store.history.points.count) saved scans across all locations")
          Spacer()
          Button("Erase history…", role: .destructive) { store.history.confirming = true }
            .disabled(store.history.points.isEmpty && store.history.failure == nil)
        }.alert("Erase local scan history?", isPresented: $store.history.confirming) {
          Button("Cancel", role: .cancel) {}
          Button("Erase history", role: .destructive) { store.history.erase() }
        } message: {
          Text(
            "This clears the history graph and saved comparisons. Your files, last summary and exclusions stay unchanged."
          )
        }
        if let failure = store.history.failure { Text(failure).foregroundStyle(.orange) }
      }
      Section("Suggestion exclusions") {
        Text(exclusionCount(store.plan.excluded.count))
        ForEach(store.suggestions.filter { store.plan.hidden($0) }) { row in
          HStack {
            Text(row.path).lineLimit(2).truncationMode(.middle).help(row.path)
            Spacer()
            Button("Restore") { store.plan.hide(row, false) }
          }
        }
        if !store.plan.excluded.isEmpty {
          Text(
            "Only matches from the current scan show paths. Other entries are stored as fingerprints."
          ).font(.callout)
          Button("Restore all suggestions") { store.plan.restoreSuggestions() }
        }
      }
      Section("On launch") {
        Toggle(isOn: $store.remember) {
          Text("Remember last summary")
          Text("Save category totals on this Mac without a file list.")
        }.accessibilityLabel("Remember last summary").accessibilityHint(
          "Save category totals locally without a file list.")
        Toggle(isOn: $store.autoRefresh) {
          Text("Refresh on launch")
          Text("Scan when no summary is saved or it is at least 24 hours old.")
        }.accessibilityLabel("Refresh on launch").accessibilityHint(
          "Scan when the summary is missing or at least 24 hours old.")
      }
      Section("Support Diskard") {
        Link(
          "View the project on GitHub",
          destination: URL(string: "https://github.com/connectwithprakash/diskard")!)
      }
      if !store.isDemo {
        MonitorSettings(store: store)
        TipSettings()
      }
    }.formStyle(.grouped).frame(width: 530, height: 560)
  }
}

extension View {
  @ViewBuilder func scanAction() -> some View {
    #if compiler(>=6.2)
      if #available(macOS 26.0, *) {
        buttonStyle(.glassProminent)
      } else {
        buttonStyle(.borderedProminent)
      }
    #else
      buttonStyle(.borderedProminent)
    #endif
  }
}
