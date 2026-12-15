import SwiftUI

// Separate test identity. Never walk the selected volume.
@main struct VolumeProbe: App {
  @StateObject var store = Store()
  @State var result = "Ready"
  var body: some Scene {
    Window("Diskard Volume Probe", id: "probe") {
      VStack(spacing: 14) {
        Text(
          store.locations.isEmpty
            ? "No grant" : store.locations.first?.id == "/" ? "Startup root" : "Other folder")
        Text(store.message)
        Text(result)
        Button("Check fixtures") {
          let paths = Bundle.main.object(forInfoDictionaryKey: "Fixtures") as! [String]
          let report = Worker().scan(paths)
          let dirs = ["/", "/Applications", "/Library", "/Users", "/System"].filter { path in
            guard let dir = opendir(path) else { return false }
            closedir(dir)
            return true
          }
          result =
            "Files \(report?.files ?? 0), skipped \(report?.skipped ?? 0), open: "
            + dirs.joined(separator: ", ")
        }
        Button("Scan my Mac") { store.choose(startup: true) }
        Button("Forget") {
          for path in store.locations.map(\.id) + store.expired { store.remove(path) }
          result = "Cleared"
        }
      }.padding(32).frame(minWidth: 550)
    }
  }
}
