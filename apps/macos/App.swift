import SwiftUI

@main struct DiskardApp: App {
  @StateObject private var store = Store()
  var body: some Scene {
    Window("Diskard", id: "main") {
      Content(store: store).onAppear { store.launch() }.onDisappear { store.plan.clear() }
    }
    .defaultSize(width: 940, height: 640)
    .commands {
      CommandGroup(replacing: .newItem) {
        Button("Add Folders…") { store.choose() }
          .keyboardShortcut("o").disabled(store.worker != nil)
      }
    }
    Settings { StorageSettings(store: store) }
  }
}
