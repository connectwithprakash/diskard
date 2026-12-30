import SwiftUI

/// Synthetic state has its own keys. No URLs or bookmarks are accepted as input.
struct DemoLibrary {
  static let mac = "/Sample Mac"
  static let downloads = mac + "/Downloads"
  static let empty = mac + "/Empty"
  static let cloud = mac + "/Documents/Cloud samples"
  static let scopes = [mac, downloads, empty, cloud]
  private let defaults: UserDefaults?
  var removed: Set<String> { didSet { defaults?.set(Array(removed), forKey: "sample.trash") } }
  var growth: UInt32 { didSet { defaults?.set(Int(growth), forKey: "sample.growth") } }
  var partial = false
  var failNext = false
  var resetting = false
  init(defaults: UserDefaults? = nil, reset: Bool = false) {
    self.defaults = defaults
    if reset {
      defaults?.removeObject(forKey: "sample.trash")
      defaults?.removeObject(forKey: "sample.growth")
    }
    removed = Set(defaults?.stringArray(forKey: "sample.trash") ?? [])
    growth = UInt32(clamping: defaults?.integer(forKey: "sample.growth") ?? 0)
  }
  struct Request: Encodable {
    let scope: String
    let removed: Set<String>
    let growth: UInt32
    let partial: Bool
  }
  func request(_ scope: String) -> Request {
    Request(scope: scope, removed: removed, growth: growth, partial: partial)
  }
}

extension Store {
  func copyForMode(_ live: String, _ sample: String) -> String { isDemo ? sample : live }
  func growSample() {
    guard isDemo, worker == nil, !cleanup.running, !cleanup.showing, !plan.reviewing else { return }
    demo.removed.remove(DemoLibrary.downloads + "/Notes.txt")
    demo.growth = min(demo.growth, 999) + 1
    useSample(scanPaths.first == DemoLibrary.downloads ? DemoLibrary.downloads : DemoLibrary.mac)
  }
}

struct DemoMenu: View {
  @ObservedObject var store: Store
  var body: some View {
    Menu {
      Section("Scan a sample") {
        Button("Sample Mac") { store.scanMac() }
        Button("Downloads only") { store.useSample(DemoLibrary.downloads) }
        Button("Cloud samples") { store.useSample(DemoLibrary.cloud) }
        Button("Empty folder") { store.useSample(DemoLibrary.empty) }
        Button("Partial access") { store.useSample(DemoLibrary.mac, partial: true) }
      }
      Section("Try a change") {
        Button("Grow Notes.txt by 1 MB and rescan") { store.growSample() }
        Toggle("Fail next simulated move", isOn: $store.demo.failNext)
        Button("Restore sample items") { store.restoreDemo() }.disabled(store.demo.removed.isEmpty)
      }
      Divider()
      Button("Reset demo…") { store.demo.resetting = true }
    } label: {
      Label("Demo Mode", systemImage: "play.circle.fill")
    }
    .fixedSize().help("Sample data and simulated cleanup")
    .disabled(
      store.worker != nil || store.cleanup.running || store.cleanup.showing || store.plan.reviewing
    )
    .alert("Reset Demo Mode?", isPresented: $store.demo.resetting) {
      Button("Cancel", role: .cancel) {}
      Button("Reset demo", role: .destructive) { store.resetDemo() }
    } message: {
      Text(
        "Reset sample files, demo history and demo settings. Your Mac and live Diskard data stay unchanged."
      )
    }
  }
}

// Do not construct a live Store until the user chooses it. Its initializer
// resolves saved bookmarks, even if refresh on launch is disabled.
@MainActor final class Session: ObservableObject {
  @Published private(set) var store: Store?
  private let defaults: UserDefaults?
  private let historyFile: URL?
  init(
    arguments: [String] = Array(CommandLine.arguments.dropFirst()),
    defaults: UserDefaults? = .standard, historyFile: URL? = nil
  ) {
    self.defaults = defaults
    self.historyFile = historyFile
    if arguments.contains("--demo") { start(demo: true) }
  }
  func start(demo: Bool) {
    guard store == nil else { return }
    store = Store(defaults: defaults, historyFile: historyFile, isDemo: demo)
  }
}
