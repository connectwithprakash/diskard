import SwiftUI

// Test-only executable compiled with the same SwiftUI views, sandbox and scan engine.
@main @MainActor final class HostedInteraction: NSObject, NSApplicationDelegate {
  static func main() {
    let delegate = HostedInteraction()
    NSApplication.shared.delegate = delegate
    DispatchQueue.main.asyncAfter(deadline: .now() + 120) { exit(1) }
    withExtendedLifetime(delegate) { NSApplication.shared.run() }
  }

  func application(_ app: NSApplication, open urls: [URL]) {
    guard urls.count == 1, let root = urls.first,
      root.deletingLastPathComponent().path == "/private/tmp/diskard-b8-interaction",
      ["small", "large"].contains(root.lastPathComponent)
    else { exit(1) }
    Task { await exercise(root) }
  }

  private func energy() -> UInt64? {
    var usage = rusage_info_v6()
    let status = withUnsafeMutablePointer(to: &usage) { ptr in
      ptr.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
        proc_pid_rusage(getpid(), RUSAGE_INFO_V6, $0)
      }
    }
    return status == 0 && usage.ri_energy_nj > 0 ? usage.ri_energy_nj : nil
  }

  func exercise(_ root: URL) async {
    let clock = { ProcessInfo.processInfo.systemUptime }
    let large = root.lastPathComponent == "large"
    let store = Store(defaults: nil)
    store.add([root])
    precondition(store.locations.count == 1)
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 940, height: 640),
      styleMask: [.titled, .resizable], backing: .buffered, defer: false)
    window.contentView = NSHostingView(rootView: Content(store: store))
    window.makeKeyAndOrderFront(nil)
    func frame() async {
      try? await Task.sleep(for: .milliseconds(30))
      window.contentView!.layoutSubtreeIfNeeded()
      window.displayIfNeeded()
    }
    await frame()
    precondition(window.isVisible && store.worker == nil)
    print("READY", clock(), getpid())
    fflush(stdout)
    for phase in 0...(large ? 3 : 0) {
      let priorEnergy = energy()
      let start = clock()
      let old = store.snapshot?.date
      store.scan()
      while store.worker != nil { try? await Task.sleep(for: .milliseconds(5)) }
      await frame()
      let report = store.snapshot!.report
      precondition(report.complete && report.files == (large ? 100_000 : 200))
      precondition(!store.stale && store.snapshot?.date != old)
      var usage = rusage()
      getrusage(RUSAGE_SELF, &usage)
      let cpu =
        Double(usage.ru_utime.tv_sec + usage.ru_stime.tv_sec)
        + Double(usage.ru_utime.tv_usec + usage.ru_stime.tv_usec) / 1e6
      print("SCAN", phase, clock() - start, usage.ru_maxrss / 1_048_576, cpu)
      if let before = priorEnergy, let after = energy(), after > before {
        print("ENERGY_NJ", phase, after - before)
      } else {
        print("ENERGY_NJ", phase, "unavailable")
      }
      if large && phase == 0 {
        let date = store.snapshot!.date
        store.scan()
        while store.visited == 0 && store.worker != nil {
          try? await Task.sleep(for: .milliseconds(5))
        }
        precondition(store.worker != nil)
        store.selected = "Documents"
        window.setContentSize(NSSize(width: 760, height: 520))
        await frame()
        precondition(store.worker != nil && store.selected == "Documents")
        // Exercise the actual results scroll view while the prior index is displayed.
        func scrollResults(_ view: NSView) -> Bool {
          if let scroll = view as? NSScrollView, let document = scroll.documentView,
            scroll.bounds.width > 300, document.frame.height > scroll.bounds.height + 80
          {
            scroll.contentView.scroll(to: NSPoint(x: 0, y: 80))
            scroll.reflectScrolledClipView(scroll.contentView)
            return scroll.contentView.bounds.origin.y > 0
          }
          return view.subviews.contains { scrollResults($0) }
        }
        var scrolled = false
        for _ in 0..<4 where !scrolled && store.worker != nil {
          await frame()
          scrolled = scrollResults(window.contentView!)
        }
        print("SCROLL", scrolled, store.visited, store.worker != nil)
        precondition(store.worker != nil)
        store.selected = nil
        let stop = clock()
        store.stop()
        while store.worker != nil { try? await Task.sleep(for: .milliseconds(5)) }
        await frame()
        let elapsed = clock() - stop
        print("STOP", elapsed)
        let count = store.visited
        try? await Task.sleep(for: .milliseconds(300))
        precondition(
          store.message.contains("stopped") && store.stale && store.snapshot?.date == date)
        precondition(store.visited == count && !store.canPlan && elapsed <= 1)
      }
    }
    print("PASS")
    fflush(stdout)
    exit(0)
  }
}
