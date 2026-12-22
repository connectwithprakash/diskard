import SwiftUI

// Two executables share only a disposable defaults domain and synthetic history.
@main struct UpgradeChecks {
  @MainActor static func main() async throws {
    let args = CommandLine.arguments
    guard args.count == 4, UUID(uuidString: args[2]) != nil else { exit(2) }
    let suite = "diskard.upgrade." + args[2]
    let defaults = UserDefaults(suiteName: suite)!
    let file = URL(fileURLWithPath: args[3]).appendingPathComponent("demo.json")
    let session = Session(arguments: [], defaults: defaults, historyFile: file)
    precondition(session.store == nil)
    session.start(demo: true)
    let store = session.store!
    precondition(
      store.isDemo && store.locations.allSatisfy { !$0.scoped && $0.url.path == DemoLibrary.mac }
        && store.plan.items.isEmpty)
    precondition(store.worker == nil && !store.cleanup.running && store.demo.removed.isEmpty)
    switch args[1] {
    case "seed":
      store.history.enabled = true
      store.remember = true
      store.scanMac()
      for _ in 0..<500 where store.worker != nil { try await Task.sleep(for: .milliseconds(10)) }
      store.chooseItem(store.suggestions.first!, true)
      precondition(store.plan.items.count == 1 && store.history.points.count == 1)
      defaults.set(store.history.points[0].id.uuidString, forKey: "fixtureID")
      precondition(defaults.synchronize())
      print("Seeded one complete Demo scan and unconfirmed selection")
    case "verify":
      defer { defaults.removePersistentDomain(forName: suite) }
      precondition(store.restored && store.history.enabled && store.history.points.count == 1)
      let point = store.history.points[0]
      precondition(point.id.uuidString == defaults.string(forKey: "fixtureID"))
      precondition(point.total == store.snapshot?.report.bytes && point.scope == store.historyScope)
      precondition(!store.canPlan && !store.plan.reviewing && !store.cleanup.showing)
      print("Upgrade preserved Demo history and scope without executing or restoring a plan")
    default: exit(2)
    }
  }
}
