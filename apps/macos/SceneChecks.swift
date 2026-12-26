import SwiftUI

// Compiled only into a separate, sandboxed Demo app. Deliver events within this
// process so these checks require neither Accessibility grants nor user files.
@MainActor enum SceneChecks {
  static var started = false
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
    store.scanMac()
    for _ in 0..<200 where store.worker != nil { await wait(50) }
    require(store.index != nil && store.suggestions.count == 2, "Sample Mac")
    if CommandLine.arguments.contains("--sample-receipt") {
      for row in store.suggestions { store.chooseItem(row, true) }
      store.demo.failNext = true
      store.reviewPlan()
      store.plan.validate()
      store.confirmMove()
      for _ in 0..<200 where store.cleanup.running { await wait(50) }
      await wait(1200)
      require(
        store.cleanup.retryable.count == 1 && store.cleanup.moved.count == 1, "mixed Demo receipt")
      guard let window = main.attachedSheet, window.isKeyWindow else { exit(1) }
      func tableIn(_ view: NSView) -> NSTableView? {
        if let table = view as? NSTableView { return table }
        for child in view.subviews { if let table = tableIn(child) { return table } }
        return nil
      }
      guard let table = tableIn(window.contentView!), window.makeFirstResponder(table) else {
        exit(1)
      }
      var seen = [Int]()
      for _ in 0..<430 {
        let row = table.selectedRow
        if seen.last != row {
          seen.append(row)
          print("Demo receipt selected row", row)
          fflush(stdout)
        }
        await wait(100)
      }
      exit(0)
    }
    for trial in 1...4 {
      key(main, ",", 43)
      await wait(950)
      guard let settings = NSApp.keyWindow, settings !== main, settings.isVisible else {
        print("Missing Settings")
        exit(1)
      }
      key(settings, "w", 13)
      await wait()
      require(!settings.isVisible && main.isKeyWindow, "Settings dismissal")
      key(main, "6", 22)
      await wait()
      require(store.selected == "Documents", "command after Settings")
      store.selected = nil
      await wait()
      print("Settings round trip passed", trial)
    }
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
    for attempt in 1...2 {
      guard let sheet = main.attachedSheet, store.plan.reviewing else {
        print("Missing Review on attempt", attempt)
        exit(1)
      }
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
      if attempt == 1 {
        print("Review return target", String(describing: main.firstResponder.map { type(of: $0) }))
        require(main.firstResponder === origin, "Review first responder")
        key(main, " ", 49, [])
        await wait()
      }
    }
    print("Review cancellation and keyboard reopen passed")
    exit(0)
  }
}
