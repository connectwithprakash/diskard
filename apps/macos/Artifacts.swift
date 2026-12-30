import SwiftUI

struct ArtifactGroup: Codable, Identifiable {
  let kind, path: String
  let categories: [String: UInt64]
  let bytes, files: UInt64
  let latest: Int64?
  var id: String { path }
  var developer: Bool {
    [
      "xcode", "npm", "docker", "ollama", "rustDebug", "hermesInstall", "hermesCache", "uv", "pip",
      "simulator", "deviceSupport",
    ].contains(kind)
  }
  var name: String { URL(fileURLWithPath: path).lastPathComponent }
  var projectLabel: String {
    let folder =
      kind == "buildLogs"
      ? URL(fileURLWithPath: path).deletingLastPathComponent().deletingLastPathComponent()
        .lastPathComponent : name
    guard folder.count > 29, folder.suffix(29).first == "-",
      folder.suffix(28).utf8.allSatisfy({ 97...122 ~= $0 })
    else { return folder }
    return String(folder.dropLast(29)) + " · " + String(folder.suffix(6))
  }
  var symbol: String {
    switch kind {
    case "hermesInstall": return "shippingbox"
    case "hermesCache", "uv", "pip": return "archivebox"
    case "simulator", "deviceSupport": return "iphone"
    case "xcode", "rustDebug": return "hammer"
    case "npm": return "shippingbox"
    case "docker": return "externaldrive"
    case "ollama": return "cube"
    case "backup": return "iphone"
    case "cache", "managedCache": return "archivebox"
    case "logs", "buildLogs", "managedLogs": return "doc.text"
    default: return "lock"
    }
  }
  var title: String {
    switch kind {
    case "rustDebug":
      return "Rust debug builds · "
        + URL(fileURLWithPath: path).deletingLastPathComponent().deletingLastPathComponent()
        .lastPathComponent
    case "hermesInstall": return "Hermes · " + name
    case "hermesCache": return "Hermes cache · " + name
    case "uv", "pip": return kind + " package cache"
    case "simulator":
      if name.hasSuffix("_iOSSimulatorRuntime") { return "iOS simulator runtimes" }
      if name.hasSuffix("_watchOSSimulatorRuntime") { return "watchOS simulator runtimes" }
      return path.hasSuffix("/Library/Developer/CoreSimulator") && !path.contains("/Users/")
        ? "Shared simulator data" : "Simulator devices and data"
    case "deviceSupport": return "Xcode · iOS device support"
    case "xcode": return "Xcode · " + projectLabel
    case "npm": return "npm package cache"
    case "buildLogs":
      return "Xcode logs · " + projectLabel
    case "backup": return "Device backups"
    case "system": return "macOS files"
    case "managedCache": return "Shared caches"
    case "managedLogs": return "Shared logs"
    case "docker": return "Docker Desktop"
    case "ollama": return "Ollama models"
    case "cache": return "Cache · " + name
    case "logs": return "Logs · " + name
    default: return "Unknown owner"
    }
  }
  var guidance: String {
    switch kind {
    case "rustDebug":
      return
        "Locked · Check the project and any running builds before using Cargo to manage build outputs."
    case "hermesInstall":
      return "Locked · Hermes installations may contain active environments. Review them in Hermes."
    case "hermesCache", "uv", "pip":
      return
        "Locked · Use the package manager to review shared cache entries. Offline installs may depend on them."
    case "simulator":
      return
        "Locked · Review runtimes in Xcode Settings and simulated devices in Devices and Simulators. Device data may include app state."
    case "deviceSupport":
      return "Locked · Xcode uses these files to debug connected devices."
    case "xcode":
      return
        "DerivedData folder. Only verified object files with build records unchanged for 30 days qualify. Rebuilding takes time."
    case "npm":
      return
        "Only verified inactive entries can be selected. Offline installs may fail until packages download again."
    case "buildLogs":
      return
        "Only logs listed in a build manifest and unchanged for 30 days qualify. Moving a log removes diagnostic history."
    case "backup": return "Locked · Connect the device and use Manage Backups in Finder."
    case "system": return "Locked · macOS manages these files. Review Storage in System Settings."
    case "managedCache", "managedLogs":
      return "Locked · Shared location. Review in the owning app or with your administrator."
    case "docker":
      return
        "Locked · Inspect disk usage in Docker Desktop. Virtual disks may contain shared images and volumes."
    case "ollama":
      return "Locked · Use ollama list to inspect models. Multiple models can share the same blobs."
    case "cache", "logs":
      let hint = [
        "com.apple.Safari": "Safari", "com.apple.dt.Xcode": "Xcode",
        "com.google.Chrome": "Google Chrome",
      ][name]
      if let hint {
        return "Locked · Folder identifier suggests " + hint
          + ". Ownership is unverified. Review in the app."
      }
      fallthrough
    default:
      return
        "Locked · Unknown owner. A path alone cannot establish that these files are safe to remove."
    }
  }
}

// Read only bounded build metadata and a format header during individual review.
// Refuse links in every path component and never fetch a placeholder.
enum XcodeEvidence {
  static func oldFile(_ url: URL, limit: Int, header: Bool = false) -> Data? {
    var info = stat()
    let cutoff = Int(Date().timeIntervalSince1970) - 30 * 86400
    guard ItemRow.pathAccess(url.path, info: &info) == .local, info.st_mode & S_IFMT == S_IFREG,
      info.st_uid == getuid(), info.st_nlink == 1, info.st_size > 0,
      info.st_mtimespec.tv_sec > 0, info.st_mtimespec.tv_sec <= cutoff,
      header || info.st_size <= limit, !FileManager.default.isUbiquitousItem(at: url)
    else { return nil }
    let fd = open(url.path, O_RDONLY | O_NOFOLLOW_ANY | O_NONBLOCK | O_CLOEXEC)
    guard fd >= 0 else { return nil }
    defer { close(fd) }
    var actual = stat()
    guard fstat(fd, &actual) == 0,
      ItemRow.resident(flags: actual.st_flags, name: url.lastPathComponent),
      actual.st_dev == info.st_dev, actual.st_ino == info.st_ino,
      actual.st_size == info.st_size, actual.st_mtimespec.tv_sec == info.st_mtimespec.tv_sec,
      actual.st_mtimespec.tv_nsec == info.st_mtimespec.tv_nsec
    else { return nil }
    let count = header ? limit : Int(actual.st_size)
    var data = Data(count: count)
    guard data.withUnsafeMutableBytes({ read(fd, $0.baseAddress, count) }) == count else {
      return nil
    }
    return data
  }

  static func project(_ row: ItemRow, home: String) -> URL? {
    let base = home + "/Library/Developer/Xcode/DerivedData/"
    guard row.path.hasPrefix(base),
      let folder = row.path.dropFirst(base.count).split(separator: "/").first,
      folder.count > 29, folder.suffix(29).first == "-",
      folder.suffix(28).utf8.allSatisfy({ 97...122 ~= $0 })
    else { return nil }
    return URL(fileURLWithPath: base + folder, isDirectory: true)
  }

  static func verified(_ row: ItemRow, home: String) -> Bool {
    let cutoff = Date().addingTimeInterval(-30 * 86400)
    guard let root = project(row, home: home),
      ["o", "xcactivitylog"].contains(row.url.pathExtension),
      let info = oldFile(root.appendingPathComponent("info.plist"), limit: 131072),
      let dict = try? PropertyListSerialization.propertyList(from: info, format: nil)
        as? [String: Any],
      let lastAccess = dict["LastAccessedDate"] as? Date, lastAccess.timeIntervalSince1970 > 0,
      lastAccess <= cutoff,
      let workspace = dict["WorkspacePath"] as? String, workspace.hasPrefix("/"),
      let manifest = oldFile(
        root.appendingPathComponent("Logs/Build/LogStoreManifest.plist"), limit: 2_097_152),
      let plist = try? PropertyListSerialization.propertyList(from: manifest, format: nil)
        as? [String: Any],
      let logs = plist["logs"] as? [String: [String: Any]], !logs.isEmpty,
      logs.values.allSatisfy({ log in
        guard let start = log["timeStartedRecording"] as? Double,
          let end = log["timeStoppedRecording"] as? Double
        else { return false }
        return start > 0 && start <= end && end <= cutoff.timeIntervalSinceReferenceDate
      })
    else { return false }
    let parts = row.path.dropFirst(root.path.count + 1).split(separator: "/").map(String.init)
    if row.url.pathExtension == "xcactivitylog" {
      let id = row.url.deletingPathExtension().lastPathComponent
      return parts == ["Logs", "Build", row.name] && UUID(uuidString: id) != nil
        && logs[id]?["fileName"] as? String == row.name
        && logs[id]?["domainType"] as? String == "Xcode.IDEActivityLogDomainType.BuildLog"
        && oldFile(row.url, limit: 3, header: true) == Data([31, 139, 8])
    }
    guard parts.count == 8, parts[0] == "Build", parts[1] == "Intermediates.noindex",
      parts[2].hasSuffix(".build"), parts[4].hasSuffix(".build"), parts[5] == "Objects-normal",
      ["arm64", "x86_64"].contains(parts[6]),
      let magic = oldFile(row.url, limit: 16, header: true),
      magic.prefix(4) == Data([207, 250, 237, 254]),
      magic.suffix(4) == Data([1, 0, 0, 0])
    else { return false }
    let folder = row.url.deletingLastPathComponent()
    let list = String(parts[4].dropLast(6))
    for name in Set([list, String(parts[2].dropLast(6))]) {
      if let data = oldFile(
        folder.appendingPathComponent(name + ".LinkFileList"), limit: 2_097_152),
        let lines = String(data: data, encoding: .utf8),
        lines.split(separator: "\n").contains(Substring(row.path))
      {
        return true
      }
    }
    return false
  }
}

enum ArtifactPage: String, CaseIterable {
  case system = "System Data"
  case tools = "Developer tools"
  var symbol: String { self == .system ? "externaldrive" : "hammer" }
}

final class ArtifactSelection: ObservableObject {
  @Published var groupPath: String?
  @Published var bucket: String?
  @Published var search = ""
  @Published var expanded = Set<String>()
}
struct ArtifactBrowser: View {
  @ObservedObject var store: Store
  @State private var guided: ArtifactGroup?
  let page: ArtifactPage
  let index: ScanIndex
  @ObservedObject private var selection: ArtifactSelection
  init(store: Store, page: ArtifactPage, index: ScanIndex) {
    self.store = store
    self.page = page
    self.index = index
    self.selection = store.investigation(page)
  }
  var body: some View {
    let groups = (store.snapshot?.report.artifacts ?? []).filter {
      $0.developer == (page == .tools)
    }
    if let path = selection.groupPath, let category = selection.bucket,
      let group = groups.first(where: { $0.path == path && $0.categories[category] != nil })
    {
      HStack {
        Button("All groups", systemImage: "chevron.left") {
          selection.groupPath = nil
          selection.bucket = nil
        }
        Text(group.title).fontWeight(.semibold).lineLimit(1).truncationMode(.middle).help(path)
          .accessibilityHint(path)
        Spacer()
        Text(category).foregroundStyle(.secondary)
      }
      ExplorerView(store: store, model: store.session(for: category, group: path), index: index)
        .id(path + "\u{0}" + category)
    } else {
      let visible = groups.filter {
        selection.search.isEmpty || $0.title.localizedCaseInsensitiveContains(selection.search)
          || $0.path.localizedCaseInsensitiveContains(selection.search)
      }.sorted { $0.bytes == $1.bytes ? $0.path < $1.path : $0.bytes > $1.bytes }
      VStack(alignment: .leading, spacing: 10) {
        Text(
          page == .system
            ? "Accessible contributors already counted in Storage. This view cannot reproduce Apple’s System Data total."
            : "Grouped by tool and location. Modification dates alone cannot tell you whether a project is still in use."
        )
        .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        HStack {
          TextField("Filter groups or paths", text: $selection.search).textFieldStyle(
            .roundedBorder)
          if !visible.isEmpty {
            let ids = Set(visible.map(\.id))
            let all = ids.isSubset(of: selection.expanded)
            Button(all ? "Collapse all" : "Expand all") {
              if all { selection.expanded.subtract(ids) } else { selection.expanded.formUnion(ids) }
            }
          }
        }
        ScrollView {
          LazyVStack(alignment: .leading, spacing: DiskStyle.inset) {
            if visible.isEmpty {
              Text(
                selection.search.isEmpty
                  ? "No recognized locations in this scan. Unreadable sizes remain unknown."
                  : "No matching groups."
              ).foregroundStyle(.secondary)
            }
            ForEach(visible) { group in
              DisclosureGroup(
                isExpanded: Binding(
                  get: { selection.expanded.contains(group.id) },
                  set: { value in
                    if value {
                      selection.expanded.insert(group.id)
                    } else {
                      selection.expanded.remove(group.id)
                    }
                  })
              ) {
                VStack(alignment: .leading, spacing: DiskStyle.gap) {
                  Text(group.path).font(.callout).textSelection(.enabled).fixedSize(
                    horizontal: false, vertical: true)
                  Text(group.guidance).foregroundStyle(.secondary).fixedSize(
                    horizontal: false, vertical: true)
                  if group.cleanupGuide != nil {
                    Button("Cleanup guide", systemImage: "list.bullet.clipboard") { guided = group }
                      .accessibilityLabel("Cleanup guide for " + group.title + ", " + group.path)
                  }
                  ForEach(group.categories.keys.sorted(), id: \.self) { key in
                    Button {
                      selection.bucket = key
                      selection.groupPath = group.id
                    } label: {
                      HStack {
                        Text(group.categories.count == 1 ? "Browse files" : "Inspect " + key)
                        Spacer()
                        Text(size(group.categories[key, default: 0])).monospacedDigit()
                        Image(systemName: "chevron.right")
                      }.contentShape(Rectangle())
                    }.buttonStyle(.plain).foregroundStyle(Color.accentColor)
                  }
                }.padding(.top, 6)
              } label: {
                HStack {
                  Image(systemName: group.symbol).foregroundStyle(Color.accentColor).frame(
                    width: 22)
                  VStack(alignment: .leading, spacing: 3) {
                    Text(group.title).fontWeight(.semibold).lineLimit(1).truncationMode(.middle)
                    Text(
                      fileCount(group.files)
                        + (group.latest.map {
                          " · Modified "
                            + Date(timeIntervalSince1970: Double($0)).formatted(
                              date: .abbreviated, time: .omitted)
                        } ?? "")
                    ).font(.caption).foregroundStyle(.secondary)
                  }
                  Spacer()
                  Text(size(group.bytes)).monospacedDigit()
                }.contentShape(Rectangle()).onTapGesture {
                  selection.expanded.formSymmetricDifference([group.id])
                }
              }.diskPanel()
            }
            if page == .system {
              Label("Snapshots and protected locations", systemImage: "lock").font(.headline)
              Text(
                "Snapshot size is unknown. Check APFS snapshots in Disk Utility. Diskard never assigns unscanned space to a folder."
              ).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
          }.padding(3)
        }
        PlanTray(store: store, visible: [])
      }.sheet(item: $guided) { group in
        if let guide = group.cleanupGuide {
          DeveloperGuideSheet(store: store, group: group, guide: guide)
        }
      }
    }
  }
}
