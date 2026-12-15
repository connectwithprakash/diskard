import Charts
import SwiftUI

func size(_ bytes: UInt64) -> String {
  ByteCountFormatter.string(fromByteCount: Int64(clamping: bytes), countStyle: .decimal)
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
    let x = point.x - 85
    let y = point.y - 85
    let radius = hypot(x, y)
    guard radius >= 85 * 0.73, radius <= 85 else { return nil }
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
struct Content: View {
  @ObservedObject var store: Store
  var body: some View {
    Group {
      if !store.started {
        VStack(spacing: 20) {
          Image(systemName: "folder.badge.gearshape").font(.system(size: 60)).foregroundStyle(.blue)
          Text("Where’s my space going?").font(.largeTitle.bold())
          if let summary = store.volumeSummary { Text(summary).monospacedDigit() }
          VStack(alignment: .leading, spacing: 14) {
            Label("Names and sizes stay on this Mac.", systemImage: "lock")
            Label("Read-only scan. Stop at any time.", systemImage: "hand.raised")
            Label("Protected locations may be skipped.", systemImage: "folder")
          }.padding(22).background(.quaternary, in: RoundedRectangle(cornerRadius: 14))
          Button("Scan my Mac…") { store.scanMac() }.buttonStyle(.borderedProminent)
            .controlSize(.large).keyboardShortcut(.defaultAction)
          Text(
            "Choose your startup disk or specific folders. You can forget access in the sidebar."
          ).font(
            .callout
          ).foregroundStyle(.secondary)
          Button("Choose specific folders…") { store.choose() }
        }.padding(30).frame(maxWidth: .infinity, maxHeight: .infinity)
      } else {
        HStack(spacing: 0) {
          VStack(alignment: .leading, spacing: 14) {
            Button {
              store.selected = nil
            } label: {
              Label("Overview", systemImage: "chart.pie").font(.headline).frame(
                maxWidth: .infinity, alignment: .leading
              ).padding(9).background(
                .blue.opacity(store.selected == nil ? 0.12 : 0),
                in: RoundedRectangle(cornerRadius: 8))
            }.buttonStyle(.plain)
            Label("Scan locations", systemImage: "folder").font(.headline)
            ScrollView {
              VStack(alignment: .leading, spacing: 14) {
                ForEach(store.locations) { loc in
                  HStack {
                    VStack(alignment: .leading) {
                      Text(loc.id == "/" ? "Startup disk" : loc.url.lastPathComponent).bold()
                      if store.hasStartup && loc.id != "/" {
                        Text("Additional access").font(.caption)
                      }
                      Text(loc.id).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                        .truncationMode(.middle)
                      if store.temporary(loc.id) { Text("This session only").font(.caption) }
                    }.help(loc.id)
                    Spacer()
                    Button {
                      store.remove(loc.id)
                    } label: {
                      Image(systemName: "minus.circle")
                    }.buttonStyle(.plain).accessibilityLabel("Remove " + loc.id)
                  }
                }
                ForEach(store.expired, id: \.self) { path in
                  VStack(alignment: .leading) {
                    Text(path == "/" ? "Startup disk" : path).lineLimit(2).truncationMode(.middle)
                    Text("Access expired").foregroundStyle(.secondary)
                    VStack(alignment: .leading) {
                      Button("Reconnect and scan…") { store.choose(replacing: path) }
                      Button("Forget") { store.remove(path) }
                    }
                  }
                }
              }
            }
            if !store.hasStartup {
              Button("Scan my Mac…") { store.scanMac() }
            }
            Button {
              store.choose()
            } label: {
              Label("Add folders…", systemImage: "plus")
            }.keyboardShortcut("o")
            Divider()
            Toggle("Remember last summary", isOn: $store.remember).help(
              "Keep category totals on this Mac. No file list is saved.")
            Toggle("Refresh on launch", isOn: $store.autoRefresh).help(
              "Scan if there is no saved summary or it is at least 24 hours old.")
            Label("Read only", systemImage: "lock").foregroundStyle(.secondary)
          }.disabled(store.worker != nil).padding(18).frame(width: 230).background(.bar)
          Divider()
          VStack(alignment: .leading, spacing: 14) {
            HStack {
              if let selected = store.selected {
                Button {
                  store.selected = nil
                } label: {
                  Label("Overview", systemImage: "chevron.left")
                }.keyboardShortcut("[")
                Text(selected).font(.title2.bold())
              } else {
                Text("Overview").font(.largeTitle.bold())
              }
              Spacer()
              if store.worker != nil {
                Button("Stop scan") { store.stop() }.keyboardShortcut(.cancelAction)
              } else {
                Button(store.snapshot == nil ? "Start scan" : "Rescan") { store.scan() }
                  .buttonStyle(.borderedProminent).keyboardShortcut("r").disabled(
                    store.locations.isEmpty)
              }
            }
            if store.worker != nil {
              HStack {
                ProgressView().controlSize(.small)
                Text(store.hasStartup ? "Scanning startup disk" : "Scanning selected folders")
                Spacer()
                Text("\(store.visited) entries examined").monospacedDigit()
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
                  Text("Review access").foregroundStyle(.blue)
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
            ScrollView {
              if let name = store.selected, let snap = store.snapshot {
                Breakdown(name: name, snap: snap, restored: store.restored)
              } else {
                VStack(alignment: .leading, spacing: 18) {
                  if let v = store.capacityNow, v.total > 0 {
                    HStack {
                      Label("Startup disk", systemImage: "internaldrive").font(.headline)
                      Spacer()
                      Text("\(size(v.free)) available").font(.title3.bold()).monospacedDigit()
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
                    Overview(
                      snap: snap, stale: store.stale, restored: store.restored,
                      selected: $store.selected)
                  } else {
                    Label("Storage by category", systemImage: "chart.pie").font(.title2.bold())
                    Text(
                      store.worker != nil
                        ? "Results will appear here when the scan finishes."
                        : store.locations.isEmpty
                          ? "Choose Scan my Mac or Add folders to see what takes up space."
                          : "Start a scan to compare categories and inspect the largest folders."
                    ).foregroundStyle(.secondary)
                    Label("Read-only · Protected locations may be skipped", systemImage: "lock")
                      .font(.callout)
                  }
                }.padding(4).frame(maxWidth: .infinity, alignment: .leading)
              }
            }.id(store.selected ?? "overview")
          }.padding(24).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .sheet(isPresented: $store.reviewing) {
              if let report = store.snapshot?.report {
                AccessReview(report: report, canAdd: store.worker == nil) {
                  store.reviewing = false
                  DispatchQueue.main.async { store.choose() }
                }
              }
            }
        }
      }
    }.frame(minWidth: 760, minHeight: 520)
  }
}

struct Overview: View {
  let snap: Snapshot
  let stale: Bool
  let restored: Bool
  @Binding var selected: String?
  var body: some View {
    let r = snap.report
    VStack(alignment: .leading, spacing: 14) {
      HStack(spacing: 24) {
        if r.bytes > 0 {
          Chart(r.slices) { s in
            SectorMark(
              angle: .value("Bytes", Double(s.group.bytes)), innerRadius: .ratio(0.73),
              angularInset: 1
            ).foregroundStyle(s.color).opacity(selected == nil || selected == s.id ? 1 : 0.45)
          }.frame(width: 170, height: 170)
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
        VStack(alignment: .leading, spacing: 8) {
          Text(
            stale
              ? "Stale results"
              : restored ? "Saved summary" : (r.complete ? "Scan complete" : "Partial results")
          ).font(
            .title2.bold())
          if r.files == 0 {
            Text(r.complete ? "No files found in the selected folders." : "Scanned size unknown")
          } else {
            Text("\(size(r.bytes)) in \(fileCount(r.files))")
          }
          Text(snap.date.formatted(date: .abbreviated, time: .standard))
          Text(
            "Categories show readable file sizes. Capacity covers the whole volume."
          ).font(.callout)
            .foregroundStyle(.secondary)
          if r.links > 0 { Text("\(r.links) symbolic links excluded").font(.caption) }
        }
      }
      if restored {
        Text("Rescan to inspect folders and applications.").foregroundStyle(.secondary)
      }
      if !r.slices.isEmpty { Text("Storage by category").font(.headline) }
      ForEach(Array(r.slices.enumerated()), id: \.element.id) { index, s in
        Button {
          selected = s.id
        } label: {
          HStack {
            Image(systemName: s.symbol).foregroundStyle(s.color).frame(width: 20)
            Text(s.id)
            Spacer()
            Text("\(fileCount(s.group.files))").foregroundStyle(.secondary)
            Text(size(s.group.bytes)).monospacedDigit().frame(minWidth: 85, alignment: .trailing)
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
          }
          .padding(8).background(
            selected == s.id ? Color.accentColor.opacity(0.1) : .clear,
            in: RoundedRectangle(cornerRadius: 7)
          ).contentShape(Rectangle())
        }.buttonStyle(.plain)
          .keyboardShortcut(KeyEquivalent(String(index + 1).first!))
          .accessibilityLabel(Text(s.id))
          .accessibilityValue(Text("\(fileCount(s.group.files)), \(size(s.group.bytes))"))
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
    LazyVStack(alignment: .leading, spacing: 12) {
      if let group {
        Text("\(size(group.bytes)) · \(fileCount(group.files))").font(.headline)
        Text(snap.date.formatted(date: .abbreviated, time: .standard)).foregroundStyle(.secondary)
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
              Image(systemName: name == "Applications" ? "app" : "folder").foregroundStyle(.blue)
              Text(URL(fileURLWithPath: row.path).lastPathComponent).bold().lineLimit(1)
                .truncationMode(.middle)
              Spacer()
              Text(fileCount(row.size.files)).foregroundStyle(.secondary)
              Text(size(row.size.bytes)).monospacedDigit().frame(minWidth: 85, alignment: .trailing)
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
    }.padding(4).frame(maxWidth: .infinity, alignment: .leading)
  }
}

struct AccessReview: View {
  @Environment(\.dismiss) var dismiss
  let report: Report
  let canAdd: Bool
  let add: () -> Void
  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      Text("Review access").font(.title.bold())
      Text(
        "Skipped sizes are unknown. Grant specific folders to include them. Some locations stay protected."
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
          : "Showing \(report.issues.count) of \(report.skipped) locations"
      ).font(.headline)
      ScrollView {
        VStack(alignment: .leading, spacing: 10) {
          ForEach(Array(report.issues.enumerated()), id: \.offset) { _, issue in
            Text(issue).textSelection(.enabled)
          }
        }.frame(maxWidth: .infinity, alignment: .leading)
      }
      HStack {
        Button("Add folders and scan…", action: add).disabled(!canAdd)
        Spacer()
        Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
      }
    }.padding(24).frame(width: 540, height: 450)
  }
}
