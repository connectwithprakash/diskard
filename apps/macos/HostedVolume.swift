import AppKit

// This entry point is packaged only by the hosted-runner test build.
@main @MainActor final class HostedVolume: NSObject, NSApplicationDelegate {
  static func main() {
    let delegate = HostedVolume()
    NSApplication.shared.delegate = delegate
    DispatchQueue.main.asyncAfter(deadline: .now() + 1150) { exit(1) }
    withExtendedLifetime(delegate) { NSApplication.shared.run() }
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

  func log(_ s: String) {
    print("METRIC " + s)
    fflush(stdout)
  }

  func application(_ application: NSApplication, open urls: [URL]) {
    log("PID "+String(getpid()))
    let roots = urls.filter { $0.path == "/" }
    let extras = urls.filter { $0.path != "/" }
    guard roots.count == 1, extras.count == 2 else {
      log("unexpected scope")
      exit(1)
    }
    let path = "/private/tmp/diskard-volume-check"
    let store = Store(defaults: nil)
    guard store.accept(roots, replacing: nil, startup: true), store.hasStartup,
      store.accept(extras, replacing: nil, startup: false), store.scanPaths.count == 3
    else {
      log("startup grant rejected")
      exit(1)
    }
    let isolated = Worker().scan(extras.map(\.path))
    log(
      "explicit files=\(isolated?.files ?? 0) models=\(isolated?.categories["AI models"]?.bytes ?? 0)"
    )
    guard isolated?.categories["AI models"]?.bytes == 196608 else { exit(1) }
    guard let bundles = isolated?.breakdown["Applications"], bundles.count == 2,
      bundles.allSatisfy({ $0.path.hasSuffix("/Duplicate.app") && $0.size.bytes == 3 }),
      bundles[0].path != bundles[1].path, isolated?.breakdown["Other"]?.count == 100
    else {
      log("duplicate or capped grouping failed")
      exit(1)
    }
    let check = Worker().scan([path + "/sample.gguf", path + "/denied"])
    log("control files=\(check?.files ?? 0) skipped=\(check?.skipped ?? 0)")
    guard check?.bytes == 65537, check?.skipped == 1, check?.complete == false else { exit(1) }
    for (label, dir) in [
      ("users", "/Users"), ("private", "/private"), ("tmp", "/private/tmp"),
      ("root-home", "/private/var/root"),
      ("privacy-db", "/Library/Application Support/com.apple.TCC"),
    ] {
      if let d = opendir(dir) {
        closedir(d)
        log(label + " open")
      } else {
        log(label + " errno=\(errno)")
      }
    }
    Task {
      let now = { ProcessInfo.processInfo.systemUptime }
      store.scan()
      while store.worker != nil && store.visited < 1000 {
        try? await Task.sleep(nanoseconds: 10_000_000)
      }
      guard store.worker != nil else {
        log("no progress")
        exit(1)
      }
      let stop = now()
      store.stop()
      while store.worker != nil { try? await Task.sleep(nanoseconds: 5_000_000) }
      log("stop_ms=\(Int((now()-stop)*1000))")
      guard store.message.contains("stopped") else { exit(1) }
      func usage() -> rusage {
        var value = rusage()
        getrusage(RUSAGE_SELF, &value)
        return value
      }
      func seconds(_ value: timeval) -> Double {
        Double(value.tv_sec) + Double(value.tv_usec) / 1_000_000
      }
      // A sleeping Swift task can resume late even when the main queue is responsive.
      // Sample that queue independently using a dispatch timer.
      @MainActor func measure(_ phase: String, previous: ScanIndex? = nil) async {
        let before = usage()
        let priorEnergy = energy()
        let start = now()
        var last = start
        var gap = 0.0
        var checkpoint: UInt64 = 250000
        var milestones: [Int] = []
        var mainLast = start
        var mainGap = 0.0
        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now(), repeating: .milliseconds(20), leeway: .milliseconds(1))
        timer.setEventHandler {
          let tick = now()
          let interval = tick - mainLast
          mainLast = tick
          mainGap = max(mainGap, interval)
          if interval > 0.1 {
            self.log(
              "late=main phase=\(phase) at_ms=\(Int((tick-start)*1000)) gap_ms=\(Int(interval*1000)) visited=\(store.visited) active=\(store.worker != nil)"
            )
          }
        }
        timer.resume()
        store.scan()
        let launch = now() - start
        while store.worker != nil {
          if let previous, store.index !== previous { exit(1) }
          try? await Task.sleep(nanoseconds: 20_000_000)
          let tick = now()
          if tick - last > 0.1 {
            log(
              "late=task phase=\(phase) at_ms=\(Int((tick-start)*1000)) gap_ms=\(Int((tick-last)*1000)) main_age_ms=\(Int((tick-mainLast)*1000)) visited=\(store.visited) active=\(store.worker != nil)"
            )
          }
          gap = max(gap, tick - last)
          last = tick
          if store.visited >= checkpoint {
            milestones.append(Int((tick - start) * 1000))
            checkpoint += 250000
          }
        }
        let elapsed = now() - start
        if let first = priorEnergy, let last = energy(), last > first { log("energy_nJ=\(last-first)") } else { log("energy unavailable") }
        timer.cancel()
        mainGap = max(mainGap, now() - mainLast)
        log("dispatch=\(phase) launch_ms=\(Int(launch*1000)) max_main_ms=\(Int(mainGap*1000))")
        let after = usage()
        let user = seconds(after.ru_utime) - seconds(before.ru_utime)
        let kernel = seconds(after.ru_stime) - seconds(before.ru_stime)
        log(
          "phase=\(phase) wall_s=\(elapsed) user_s=\(user) kernel_s=\(kernel) peak_MiB=\(after.ru_maxrss/1_048_576) max_tick_ms=\(Int(gap*1000)) milestones_ms=\(milestones)"
        )
      }
      await measure("initial")
      guard let r = store.snapshot?.report else {
        log("missing result")
        exit(1)
      }
      log(
        "files=\(r.files) bytes=\(r.bytes) skipped=\(r.skipped) links=\(r.links) models=\(r.categories["AI models"]?.bytes ?? 0)"
      )
      for key in [
        "/private", "/private/tmp", "/Users", path, path + "/denied", "/System/Volumes/Data",
      ] {
        if let issue = r.issues.first(where: { $0.hasPrefix(key + " · ") }) {
          let reason =
            issue.contains("nested volume")
            ? "device" : issue.contains("changed") ? "changed" : "other"
          log("skipped \(key) reason=\(reason)")
        }
      }
      log(
        "volume_count=\(r.volumes) sampled_issues=\(r.issues.count) protected=\(r.issues.filter { $0.contains("Permission denied") || $0.contains("Operation not permitted") }.count)"
      )
      log("users_skipped=\(r.usersSkipped) recovery_hint=\(store.message.contains("Add folders"))")
      guard !r.usersSkipped || store.message.contains("Add folders") else { exit(1) }
      guard r.reasons.values.reduce(0, +) == r.skipped,
        r.categories.values.reduce(UInt64(0), { $0 + $1.files }) == r.files,
        r.breakdown["AI models"]?.map({ $0.size.bytes }) == [131071, 65537]
      else {
        log("coverage mismatch")
        exit(1)
      }
      var capped = 0
      for (name, total) in r.categories {
        guard let rows = r.breakdown[name], !rows.isEmpty, rows.count <= 100,
          rows.map({ $0.size.bytes }) == rows.map({ $0.size.bytes }).sorted(by: >)
        else {
          log("ranking mismatch")
          exit(1)
        }
        let files = rows.reduce(UInt64(0)) { $0 + $1.size.files }
        let bytes = rows.reduce(UInt64(0)) { $0 + $1.size.bytes }
        guard files <= total.files, bytes <= total.bytes,
          rows.count == 100 || (files == total.files && bytes == total.bytes)
        else {
          log("breakdown mismatch")
          exit(1)
        }
        if files < total.files { capped += 1 }
      }
      log("categories=\(r.categories.count) capped=\(capped) reasons=\(r.reasons.count)")
      guard !r.complete, !r.cancelled, !store.stale, r.skipped > 0, r.issues.count <= 100,
        r.files > 100000, r.volumes == 1, r.capacity != nil,
        (r.categories["AI models"]?.bytes ?? 0) == 196608,
        r.categories.values.reduce(0, { $0 + $1.bytes }) == r.bytes
      else { exit(1) }
      guard let index = store.index else { exit(1) }
      for (category, total) in r.categories {
        guard let page = index.page(ItemQuery(category: category)),
          page.files == total.files, page.bytes == total.bytes, page.rows.count <= 100
        else {
          log("explorer reconciliation failed")
          exit(1)
        }
      }
      var query = ItemQuery(category: "Other")
      query.search = path + "/"
      query.extension = "xyz"
      query.page = 1
      guard let page = index.page(query), page.files == 125, page.bytes == 7875,
        page.page == 1, !page.rows.isEmpty
      else {
        log("paged marker mismatch")
        exit(1)
      }
      log("explorer_categories=\(r.categories.count) matching_files=\(page.files) page=2")
      await measure("refresh", previous: index)
      guard let next = store.index, next !== index, !store.stale,
        let updated = store.snapshot?.report, !updated.cancelled, updated.files > 100000,
        updated.categories.values.reduce(UInt64(0), { $0 + $1.files }) == updated.files,
        updated.categories.values.reduce(UInt64(0), { $0 + $1.bytes }) == updated.bytes,
        updated.categories["AI models"]?.bytes == 196608,
        updated.skipped > 0, updated.reasons.values.reduce(0, +) == updated.skipped,
        next.page(query)?.bytes == 7875, index.page(query)?.files == 125
      else { exit(1) }
      for (category, total) in updated.categories {
        guard let page = next.page(ItemQuery(category: category)),
          page.files == total.files, page.bytes == total.bytes
        else { exit(1) }
      }
      log(
        "refresh_files=\(updated.files) refresh_categories=\(updated.categories.count) refresh_skipped=\(updated.skipped)"
      )
      log("PASS")
      exit(0)
    }
  }
}
