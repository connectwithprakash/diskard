import Combine
import SwiftUI

struct StartScreen: View {
  @ObservedObject var session: Session
  var body: some View {
    VStack(spacing: 18) {
      Image(nsImage: NSApplication.shared.applicationIconImage).resizable().frame(
        width: 100, height: 100)
      Text("Welcome to Diskard").font(.largeTitle.bold())
      Text("Explore storage, review large files and decide what to keep.").foregroundStyle(
        .secondary)
      VStack(spacing: 8) {
        LaunchAction(title: "Try Demo") { session.start(demo: true) }
        Text("Sample files and simulated cleanup. No folder access needed.").font(.callout)
        Divider().padding(.vertical, 10)
        Button("Use My Mac") { session.start(demo: false) }.controlSize(.large)
        Text("Use your saved locations and refresh settings, or choose folders.").font(.callout)
      }.diskPanel(inset: DiskStyle.page).frame(width: 480)
      Text("Quit and reopen Diskard to switch modes.").font(.caption).foregroundStyle(.secondary)
    }.frame(minWidth: 760, maxWidth: .infinity, minHeight: 520, maxHeight: .infinity)
  }
}
struct SessionContent: View {
  @ObservedObject var store: Store
  var body: some View {
    Content(store: store).preferredColorScheme(store.appearance.scheme)
      .navigationTitle(store.isDemo ? "Diskard · Demo Mode" : "Diskard")
      .task { if !store.isDemo { await TipSettings.settleTips() } }
      .onAppear { store.launch() }.onReceive(
        Timer.publish(every: 3600, on: .main, in: .common).autoconnect()
      ) { store.history.prune($0) }
      .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { store.tick($0) }
      .onDisappear {
        store.cleanup.stopping = true
        store.plan.clear()
      }
  }
}
struct SessionSettings: View {
  @ObservedObject var store: Store
  var body: some View {
    StorageSettings(store: store).preferredColorScheme(store.appearance.scheme)
  }
}
private struct LocationCommands: Commands {
  @ObservedObject var session: Session

  var body: some Commands {
    let store = session.store
    CommandGroup(replacing: .newItem) {
      Button(store?.copyForMode("Add Folders…", "Scan sample Downloads") ?? "Add Folders…") {
        store?.choose()
      }.keyboardShortcut("o").disabled(store == nil)
    }
  }
}

@main struct DiskardApp: App {
  #if DISKARD_SCENE_TEST
    @StateObject private var session = Session(arguments: [], defaults: nil)
  #else
    @StateObject private var session = Session()
  #endif
  var body: some Scene {
    Window("Diskard", id: "main") {
      if let store = session.store {
        #if DISKARD_SCENE_TEST
          SessionContent(store: store).task { await SceneChecks.run(store) }
        #else
          SessionContent(store: store)
        #endif
      } else {
        #if DISKARD_SCENE_TEST
          StartScreen(session: session).task { await SceneChecks.enterDemo(session) }
        #else
          StartScreen(session: session)
        #endif
      }
    }.windowResizability(.contentMinSize).defaultSize(width: 940, height: 640)
      .commands {
        // On Sequoia a single Window scene can omit the standard Close shortcut.
        // Leave newer systems' native window commands alone.
        if #unavailable(macOS 26) {
          CommandGroup(after: .saveItem) {
            Button("Close Window") { NSApp.keyWindow?.performClose(nil) }
              .keyboardShortcut("w")
          }
        }
        LocationCommands(session: session)
      }
    Settings {
      if let store = session.store {
        SessionSettings(store: store)
      } else {
        Text("Choose a mode in Diskard to see its settings.").padding(30)
      }
    }
  }
}
