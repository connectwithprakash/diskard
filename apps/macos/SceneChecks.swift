import SwiftUI

// Compiled only into a separate, sandboxed Demo app. Deliver events within this
// process so these checks require neither Accessibility grants nor user files.
@MainActor enum SceneChecks {
  static var started = false
  static func enterDemo(_ session: Session) async {
    try? await Task.sleep(for: .milliseconds(650))
    guard session.store == nil,
      let window = NSApp.windows.first(where: { $0.isVisible && $0.title.contains("Diskard") })
    else { exit(1) }
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
    try? await Task.sleep(for: .milliseconds(650))
    guard window.isKeyWindow, NSApp.isActive else { exit(1) }
    let event = NSEvent.keyEvent(
      with: .keyDown, location: .zero, modifierFlags: [],
      timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
      context: nil, characters: "\r", charactersIgnoringModifiers: "\r", isARepeat: false,
      keyCode: 36)!
    NSApp.sendEvent(event)
    DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
      guard session.store?.isDemo == true else {
        print("Welcome Return did not enter Demo")
        exit(1)
      }
    }
  }
  static func run(_ store: Store) async {
    guard !started else { return }
    started = true
    func require(_ ok: Bool, _ label: String) {
      if !ok {
        print("Scene check failed", label)
        exit(1)
      }
    }
    func wait(_ ms: Int = 650) async { try? await Task.sleep(for: .milliseconds(ms)) }
    func key(
      _ window: NSWindow, _ text: String, _ code: UInt16,
      _ modifiers: NSEvent.ModifierFlags = .command
    ) {
      require(window.isKeyWindow && NSApp.isActive, "foreground before key \(code)")
      let event = NSEvent.keyEvent(
        with: .keyDown, location: .zero, modifierFlags: modifiers,
        timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
        context: nil, characters: text, charactersIgnoringModifiers: text,
        isARepeat: false, keyCode: code)!
      NSApp.sendEvent(event)
    }
    func menuItems(_ key: String) -> [NSMenuItem] {
      var matches = [NSMenuItem]()
      for root in NSApp.mainMenu?.items ?? [] {
        for item in root.submenu?.items ?? [] {
          if item.keyEquivalent == key && item.keyEquivalentModifierMask == .command {
            matches.append(item)
          }
        }
      }
      return matches
    }
    require(store.isDemo, "Demo required")
    await wait()
    guard let main = NSApp.windows.first(where: { $0.isVisible && $0.title.contains("Diskard") })
    else {
      print("No main window")
      exit(1)
    }
    NSApp.activate(ignoringOtherApps: true)
    main.makeKeyAndOrderFront(nil)
    await wait()
    require(main.isKeyWindow && NSApp.isActive, "foreground required")
    require(!store.started, "fresh Demo")
    key(main, "\r", 36, [])
    await wait(300)
    for _ in 0..<200 where store.worker != nil { await wait(50) }
    require(store.index != nil && store.suggestions.count == 2, "Sample Mac")
    print("RC05 Return entered Demo and completed sample scan")
    // Category shortcuts follow the current scan's size order.
    let digitCodes: [UInt16] = [18, 19, 20, 21, 23, 22, 26, 28, 25]
    guard let slot = store.snapshot?.report.slices.firstIndex(where: { $0.id == "Documents" }),
      digitCodes.indices.contains(slot) else { fatalError("Documents shortcut missing") }
    let digit = String(slot + 1), digitCode = digitCodes[slot]
    print("Sample Documents shortcut", digit)
    for trial in 1...8 {
      let immediate = trial % 2 == 1
      let inspectMenu = (trial - 1) % 4 >= 2
      key(main, ",", 43)
      await wait(950)
      guard let settings = NSApp.keyWindow, settings !== main, settings.isVisible else {
        print("Missing Settings")
        exit(1)
      }
      if inspectMenu {
        guard let menu = NSApp.windowsMenu, let view = settings.contentView else {
          print("Window menu unavailable")
          exit(1)
        }
        // Exercise native menu tracking and cancellation without sending Close twice.
        let stop = Timer(timeInterval: 0.35, repeats: false) { _ in
          MainActor.assumeIsolated { NSApp.windowsMenu?.cancelTracking() }
        }
        RunLoop.main.add(stop, forMode: .eventTracking)
        menu.popUp(positioning: nil, at: NSPoint(x: 30, y: 20), in: view)
        stop.invalidate()
        await wait()
        require(settings.isKeyWindow && settings.isVisible, "Settings focus after menu")
        print("RC11 Window menu dismissed")
      }
      let shortcuts = menuItems("w")
      print("Command-W entries", shortcuts.count)
      // Construct both events before Close so no AX read or wait can hide a race.
      func categoryEvent(_ target: NSWindow) -> NSEvent {
        NSEvent.keyEvent(
          with: .keyDown, location: .zero, modifierFlags: .command,
          timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: target.windowNumber,
          context: nil, characters: digit, charactersIgnoringModifiers: digit,
          isARepeat: false, keyCode: digitCode)!
      }
      let next = categoryEvent(main)
      let stale = categoryEvent(settings)
      key(settings, "w", 13)
      if immediate { NSApp.sendEvent(next) }
      if !immediate && trial > 4 {
        NSApp.sendEvent(stale)
        await wait(200)
        print("RC22 stale destination", store.selected ?? "Overview")
      }
      // Observe the close animation and focus handoff without reactivating either window.
      for tick in 0...60 {
        if tick == 0 || tick == 13 || tick == 60 || (!settings.isVisible && main.isKeyWindow) {
          print(
            "Settings close", trial, tick, "visible", settings.isVisible,
            "main key", main.isKeyWindow, "active", NSApp.isActive)
        }
        if !settings.isVisible && main.isKeyWindow { break }
        if tick < 60 { await wait(50) }
      }
      require(!settings.isVisible && main.isKeyWindow, "Settings dismissal")
      if !immediate {
        await wait(250)
        if store.selected != nil {
          store.selected = nil
          await wait()
        }
        key(main, digit, digitCode)
      }
      await wait()
      print("RC22 immediate", immediate, "menu", inspectMenu, "result", store.selected ?? "Overview")
      require(store.selected == "Documents", "command after Settings")
      store.selected = nil
      await wait()
      print("Settings round trip passed", trial)
    }
    let categories = store.snapshot!.report.slices
    key(main, digit, digitCode)
    await wait()
    require(store.selected == "Documents", "RC10 Documents setup")
    key(main, "2", 19)
    await wait()
    require(store.selected == categories[1].id, "RC10 direct Command-2")
    let intermediate = slot == 6 ? 5 : 6
    key(main, String(intermediate + 1), digitCodes[intermediate])
    require(store.selected == categories[intermediate].id, "RC10 first rapid destination")
    key(main, digit, digitCode)
    require(store.selected == "Documents", "RC10 second rapid destination")
    await wait()
    require(store.selected == "Documents", "RC10 settled destination")
    print("RC10 direct and rapid category changes passed")
    store.openCategory("Applications", window: main)
    await wait()
    key(main, "f", 3)
    await wait()
    guard let search = main.firstResponder as? NSTextView, search.isFieldEditor else {
      print("RC15 missing search editor")
      exit(1)
    }
    search.insertText("Studio", replacementRange: search.selectedRange())
    await wait()
    require(search.string == "Studio", "RC15 first query")
    key(main, "f", 3)
    require(search.selectedRange() == NSRange(location: 0, length: 6), "RC15 selection")
    search.insertText("Sketch", replacementRange: search.selectedRange())
    await wait()
    require(store.session(for: "Applications").query.search == "Sketch", "RC15 replacement")
    print("RC15 repeated Find passed")
    store.selected = nil
    await wait()
    for row in store.suggestions { store.chooseItem(row, true) }
    await wait()
    let ids = store.plan.items.map(\.id)
    require(ids.count == 2 && main.isKeyWindow, "review setup")
    func reviewButton(_ view: NSView) -> ReviewPlanButton.Control? {
      if let button = view as? ReviewPlanButton.Control, button.title == "Review" { return button }
      for child in view.subviews {
        if let found = reviewButton(child) { return found }
      }
      return nil
    }
    guard let origin = reviewButton(main.contentView!) else {
      print("Missing Review button")
      exit(1)
    }
    let rect = origin.convert(origin.bounds, to: nil)
    let location = NSPoint(x: rect.midX, y: rect.midY)
    func click(_ type: NSEvent.EventType) -> NSEvent {
      NSEvent.mouseEvent(
        with: type, location: location, modifierFlags: [],
        timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: main.windowNumber,
        context: nil, eventNumber: 2, clickCount: 1, pressure: 1)!
    }
    NSApp.postEvent(click(.leftMouseUp), atStart: true)
    main.sendEvent(click(.leftMouseDown))
    await wait()
    for attempt in 1...3 {
      guard let sheet = main.attachedSheet, store.plan.reviewing else {
        print("Missing Review on attempt", attempt)
        exit(1)
      }
      key(sheet, "2", 19)
      require(store.selected == nil && store.plan.reviewing, "RC10 modal containment")
      for _ in 0..<2 {
        key(sheet, "\t", 48, [])
        await wait(150)
        require(sheet.isKeyWindow, "Review containment")
      }
      key(sheet, "\u{1b}", 53, [])
      await wait()
      require(
        main.attachedSheet == nil && main.isKeyWindow && store.plan.items.map(\.id) == ids
          && !store.cleanup.running && store.demo.removed.isEmpty, "cancel retains selection")
      if attempt < 3 {
        print("Review return target", String(describing: main.firstResponder.map { type(of: $0) }))
        require(main.firstResponder === origin, "Review first responder")
        if attempt == 1 { key(main, "\r", 36, []) }
        else { key(main, " ", 49, []) }
        await wait()
      }
    }
    require(store.scanPaths == [DemoLibrary.mac], "initial sample scope")
    key(main, "o", 31)
    await wait()
    for _ in 0..<200 where store.worker != nil { await wait(50) }
    require(
      store.scanPaths == [DemoLibrary.downloads] && store.index != nil, "Command-O sample scope")
    print("Command-O sample Downloads passed")
    print("Review cancellation, focused Return and Space passed")
    let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    store.history = ScanHistory(file: file, enabled: true)
    store.scan()
    for _ in 0..<200 where store.worker != nil { await wait(50) }
    guard let baseline = store.snapshot, baseline.report.complete, !store.stale,
      !store.history.points.isEmpty else { print("No complete recorded baseline"); exit(1) }
    let before = store.history.points.map(\.id)
    store.scan()
    for _ in 0..<100 where store.visited == 0 { await wait(10) }
    require(store.worker != nil && store.visited > 0, "active rescan before Stop")
    store.stop()
    for _ in 0..<200 where store.worker != nil { await wait(50) }
    require(store.worker == nil && store.stale && store.snapshot?.date == baseline.date
      && store.history.points.map(\.id) == before, "RC12 Stop preserves recorded snapshot")
    store.scan()
    for _ in 0..<200 where store.worker != nil { await wait(50) }
    require(store.worker == nil && !store.stale && store.snapshot?.date != baseline.date
      && store.history.points.count == before.count + 1, "RC12 retry records once")
    require(ScanHistory(file: file, enabled: true).points.count == before.count + 1, "RC12 disk")
    try? FileManager.default.removeItem(at: file)
    print("RC12 recorded Stop and retry passed")
    exit(0)
  }
}
