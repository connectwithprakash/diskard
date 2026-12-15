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
            Label("Scan locations", systemImage: "folder").font(.headline)
            ScrollView {
              VStack(alignment: .leading, spacing: 14) {
                ForEach(store.locations) { loc in
                  HStack {
                    VStack(alignment: .leading) {
                      Text(loc.id == "/" ? "Startup disk" : loc.url.lastPathComponent).bold()
                      if store.hasStartup && loc.id != "/" {
                        Text("Saved for folder scans").font(.caption)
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
                      Button("Reconnect and scan…") { store.choose(replacing: path) }.disabled(
                        store.hasStartup)
                      Button("Forget") { store.remove(path) }
                    }
                  }
                }
              }
            }
            if store.hasStartup {
              Text("Remove the startup disk to return to folder scans.").font(.callout)
            } else {
              Button("Scan my Mac…") { store.scanMac() }
              Button {
                store.choose()
              } label: {
                Label("Add folders…", systemImage: "plus")
              }.keyboardShortcut("o")
            }
            Divider()
            Label("Read only", systemImage: "lock").foregroundStyle(.secondary)
          }.disabled(store.worker != nil).padding(18).frame(width: 230).background(.bar)
          Divider()
          VStack(alignment: .leading, spacing: 18) {
            HStack {
              Text("Overview").font(.largeTitle.bold())
              Spacer()
              if store.worker != nil {
                Button("Stop scan") { store.stop() }.keyboardShortcut(.cancelAction)
              } else {
                Button(store.snapshot == nil ? "Start scan" : "Rescan") { store.scan() }
                  .buttonStyle(.borderedProminent).keyboardShortcut("r").disabled(
                    store.locations.isEmpty)
              }
            }
            if !store.message.isEmpty {
              Label(store.message, systemImage: "exclamationmark.triangle").fixedSize(
                horizontal: false, vertical: true
              ).lineLimit(4).help(store.message).padding(12).frame(
                maxWidth: .infinity, alignment: .leading
              ).background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            }
            if store.worker != nil {
              Spacer()
              VStack(spacing: 14) {
                ProgressView()
                Text(
                  store.hasStartup
                    ? "Scanning startup disk"
                    : "Scanning \(store.locations.count) \(store.locations.count == 1 ? "folder" : "folders")"
                ).font(.title2)
                Text("\(store.visited) entries examined").monospacedDigit()
              }.frame(maxWidth: .infinity)
              Spacer()
            } else if let snap = store.snapshot {
              ScrollView { Overview(snap: snap, stale: store.stale, selected: $store.selected) }
            } else {
              ContentUnavailableView(
                store.hasStartup
                  ? "Ready to scan the startup disk"
                  : store.locations.isEmpty ? "Choose what to scan" : "Ready to scan",
                systemImage: "folder.badge.plus",
                description: Text(
                  store.hasStartup
                    ? "Protected locations may be skipped."
                    : store.locations.isEmpty
                      ? "Choose Scan my Mac or Add folders in the sidebar."
                      : "Only the folders listed here will be inspected."))
            }
          }.padding(26).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
      }
    }.frame(minWidth: 760, minHeight: 520)
  }
}
struct Overview: View {
  let snap: Snapshot
  let stale: Bool
  @Binding var selected: String?

  var body: some View {
    let r = snap.report
    VStack(alignment: .leading, spacing: 16) {
      if let capacity = r.capacity, let available = r.available, capacity >= available,
        capacity > 0, r.volumes == 1
      {
        HStack {
          Label("Startup volume", systemImage: "internaldrive").font(.headline)
          Spacer()
          Text("\(size(available)) available").bold()
        }
        ProgressView(value: Double(capacity - available), total: Double(capacity))
          .accessibilityLabel("Used storage")
        Text("\(size(capacity-available)) used of \(size(capacity))").foregroundStyle(.secondary)
      } else {
        Text("Volume capacity unavailable")
      }
      Divider()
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
          Text(stale ? "Stale results" : (r.complete ? "Scan complete" : "Partial results")).font(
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
      if !r.issues.isEmpty {
        DisclosureGroup("Skipped locations (\(r.skipped))") {
          Text("Check folder access and rescan. Showing up to 100 issues.").foregroundStyle(
            .secondary)
          ForEach(Array(r.issues.enumerated()), id: \.offset) { entry in
            Text(entry.element).textSelection(.enabled).frame(
              maxWidth: .infinity, alignment: .leading)
          }
        }
      }
      if let name = selected, let g = r.categories[name] {
        HStack {
          Text(name).bold()
          Spacer()
          Text("\(fileCount(g.files)) · \(size(g.bytes))")
          Button("Clear") {
            selected = nil
          }
        }.padding(12).background(.blue.opacity(0.09), in: RoundedRectangle(cornerRadius: 10))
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
            Text(size(s.group.bytes)).monospacedDigit().frame(minWidth: 95, alignment: .trailing)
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
