import Combine
import SwiftUI

@main struct DiskardApp: App {
  @StateObject private var store = Store()
  var body: some Scene {
    Window("Diskard", id: "main") {
      Content(store: store).preferredColorScheme(store.appearance.scheme).onAppear {
        store.launch()
      }.onReceive(Timer.publish(every: 3600, on: .main, in: .common).autoconnect()) {
        store.history.prune($0)
      }.onDisappear {
        store.cleanup.stopping = true
        store.plan.clear()
      }
    }
    .defaultSize(width: 940, height: 640)
    .commands {
      CommandGroup(replacing: .newItem) {
        Button("Add Folders…") { store.choose() }
          .keyboardShortcut("o").disabled(store.worker != nil || store.cleanup.running)
      }
    }
    Settings { StorageSettings(store: store).preferredColorScheme(store.appearance.scheme) }
  }
}
