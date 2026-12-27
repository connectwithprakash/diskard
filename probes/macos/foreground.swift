import AppKit
let target = URL(fileURLWithPath: CommandLine.arguments[1]).resolvingSymlinksInPath()
let config = NSWorkspace.OpenConfiguration()
config.activates = true
config.createsNewApplicationInstance = true
_ = NSApplication.shared
NSWorkspace.shared.openApplication(at: target, configuration: config) { app, _ in
  guard let app, app.bundleURL?.resolvingSymlinksInPath().path == target.path else { exit(1) }
  let pid = Int(app.processIdentifier)
  DispatchQueue.global().async {
    var visible = 0
    for tick in 1...20 {
      Thread.sleep(forTimeInterval: 0.5)
      let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
      let n = windows.filter { ($0["kCGWindowOwnerPID"] as? Int) == pid && ($0["kCGWindowLayer"] as? Int) == 0 }.count
      print("halfSeconds", tick, "windows", n, "active", app.isActive, "launched", app.isFinishedLaunching)
      if tick >= 6 && n > 0 && app.isActive && app.isFinishedLaunching { visible += 1 }
    }
    app.terminate()
    exit(visible == 15 ? 0 : 1)
  }
}
NSApp.run()
