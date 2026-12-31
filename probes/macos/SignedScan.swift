import Cocoa
import Darwin

// Test-only driver for a fresh GitHub-hosted macOS account. Only generated fixtures.
func require(_ ok: Bool, _ reason: String) {
  if !ok { print("BLOCKED", reason); exit(1) }
}
require(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted", "disposable host")
require(AXIsProcessTrusted(), "AX access unavailable")
let folder = CommandLine.arguments[1]
let mode = CommandLine.arguments.dropFirst(2).first
if mode == "recover" || mode == "dismiss" {
  require(folder.range(of: #"^/Users/runner/Downloads/diskard-signed\.[a-zA-Z0-9]{8}/Fixture$"#, options: .regularExpression) != nil, "scope")
} else {
require(folder.hasPrefix("/private/tmp/diskard-signed.") && folder.hasSuffix("/Fixture"), "scope")
}
let apps = NSRunningApplication.runningApplications(withBundleIdentifier: "org.diskard.Mac")
require(apps.count == 1, "single Diskard process")
if mode == "dismiss" {
  apps[0].activate(options: [])
  for _ in 0..<40 where !apps[0].isActive { Thread.sleep(forTimeInterval: 0.1) }
}
require(apps[0].isActive, "foreground")
let pid = apps[0].processIdentifier
let app = AXUIElementCreateApplication(pid)
func value(_ e: AXUIElement, _ attr: String) -> CFTypeRef? {
  var v: CFTypeRef?
  AXUIElementCopyAttributeValue(e, attr as CFString, &v)
  return v
}
func elements() -> [(String, AXUIElement)] {
  var nodes = [(String, AXUIElement)]()
  func visit(_ node: AXUIElement, _ depth: Int) {
    guard depth < 24 && nodes.count < 400 else { return }
    for attr in ["AXTitle", "AXDescription", "AXValue"] {
      if let label = value(node, attr) as? String, !label.isEmpty { nodes.append((label, node)) }
    }
    for child in value(node, "AXChildren") as? [AXUIElement] ?? [] { visit(child, depth + 1) }
  }
  for w in value(app, "AXWindows") as? [AXUIElement] ?? [] { visit(w, 0) }
  return nodes
}
func pause(_ seconds: Double) { Thread.sleep(forTimeInterval: seconds) }
func press(_ label: String) {
  for _ in 0..<20 {
    for (text, node) in elements() where text == label {
      if AXUIElementPerformAction(node, kAXPressAction as CFString) == .success { return }
    }
    pause(0.25)
  }
  print("Expected control", label, "visible", elements().prefix(16).map { $0.0 })
  exit(1)
}
if mode == "dismiss" {
  require(elements().contains { $0.0 == "Cleanup receipt" }, "expected the original receipt")
  press("Done")
  pause(1)
  require(!elements().contains { $0.0 == "Cleanup receipt" }, "receipt still presented")
  print("Dismissed receipt after Finder restore")
  exit(0)
}
func key(_ code: CGKeyCode, _ flags: CGEventFlags = []) {
  require(apps[0].isActive, "focus left Diskard")
  for down in [true,false] {
    let event = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)!
    event.flags = flags
    event.post(tap: .cghidEventTap)
  }
}
func metrics() -> (UInt64, Double, Int64) {
  var info = rusage_info_v6()
  let status = withUnsafeMutablePointer(to: &info) { ptr in
    ptr.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
      proc_pid_rusage(pid, RUSAGE_INFO_V6, $0)
    }
  }
  if status != 0 { return (0, -1, -1) }
  return (info.ri_energy_nj, Double(info.ri_user_time + info.ri_system_time), Int64(info.ri_resident_size))
}
if mode == "stop" {
  func waitFor(_ state: String, _ predicate: ([String]) -> Bool) {
    for _ in 0..<120 {
      let labels = elements().map { $0.0 }
      if predicate(labels) { return }
      pause(0.06)
    }
    print("State not observed", state, elements().prefix(35).map { $0.0 })
    exit(1)
  }
  func settingsCount(_ count: Int) {
    key(43, .maskCommand)
    let expected = count == 1 ? "1 saved scan across all locations" : "\(count) saved scans across all locations"
    waitFor("Settings count " + expected) { $0.contains(expected) }
    key(13, .maskCommand)
    pause(0.7)
    print("Recorded count", count)
  }
  func timestamp() -> String {
    let names = elements().map { $0.0 }
    guard let label = names.first(where: { $0.range(of: #"[0-9]+:[0-9]{2}:[0-9]{2}"#, options: .regularExpression) != nil }) else {
      print("No timestamp", names.prefix(22))
      exit(1)
    }
    return label
  }
  require(elements().contains { $0.0.contains("Demo Mode") }, "Demo required")
  press("Scan sample Mac")
  waitFor("initial scan") { $0.contains("Scan complete") && $0.contains("Scan scope · Sample Mac") }
  key(43, .maskCommand)
  waitFor("history setting") { $0.contains("Keep scan history") }
  pause(0.5)
  // In a grouped form the text label may accept AXPress without changing the switch.
  let settings = (value(app, "AXWindows") as? [AXUIElement] ?? []).filter {
    value($0, "AXTitle") as? String == "Diskard Settings"
  }
  require(settings.count == 1, "expected only one Settings window")
  func midY(_ node: AXUIElement) -> CGFloat? {
    guard let pos = value(node, "AXPosition"), let size = value(node, "AXSize") else { return nil }
    var pt = CGPoint.zero, box = CGSize.zero
    guard AXValueGetValue(pos as! AXValue, .cgPoint, &pt),
          AXValueGetValue(size as! AXValue, .cgSize, &box) else { return nil }
    return pt.y + box.height/2
  }
  guard let label = elements().first(where: { $0.0 == "Keep scan history" }),
        let labelY = midY(label.1) else { print("Recording label missing"); exit(1) }
  var controls = [AXUIElement]()
  func findControl(_ node: AXUIElement, depth: Int) {
    guard depth < 24 else { return }
    if let role = value(node, "AXRole") as? String, ["AXCheckBox", "AXSwitch"].contains(role),
       let y = midY(node), abs(y - labelY) < 10 { controls.append(node) }
    for child in value(node, "AXChildren") as? [AXUIElement] ?? [] {
      findControl(child, depth: depth+1)
    }
  }
  findControl(settings[0], depth: 0)
  require(controls.count == 1, "unique recording toggle aligned with label")
  let toggle = controls[0]
  require((value(toggle, "AXValue") as? NSNumber)?.intValue == 0, "expected recording off")
  require(AXUIElementPerformAction(toggle, kAXPressAction as CFString) == .success, "enable recording")
  pause(0.6)
  require((value(toggle, "AXValue") as? NSNumber)?.intValue == 1, "expected recording on")
  print("Recording enabled")
  key(13, .maskCommand)
  pause(0.7)
  press("Rescan")
  waitFor("recording started") { $0.contains("Stop scan") }
  waitFor("complete baseline") { $0.contains("Scan complete") && !$0.contains("Stop scan") }
  let baseline = timestamp()
  settingsCount(1)
  key(15, .maskCommand)
  waitFor("active refresh") { labels in
    labels.contains("Stop scan") && labels.contains("Refreshing · Previous results shown")
      && labels.contains { $0.hasSuffix(" examined") && !$0.hasPrefix("0 ") }
  }
  press("Stop scan")
  waitFor("stale retained snapshot") { labels in
    labels.contains("Stale results") && labels.contains(baseline) && labels.contains { $0.hasPrefix("Scan stopped.") }
      && !labels.contains("Stop scan")
  }
  settingsCount(1)
  require(timestamp() == baseline, "baseline changed after Stop")
  print("RC12 active Stop kept one unchanged saved observation and showed stale results")
  press("Rescan")
  waitFor("completed retry") { $0.contains("Scan complete") && !$0.contains("Stop scan") }
  require(timestamp() != baseline, "retry timestamp unchanged")
  settingsCount(2)
  print("RC12 successful retry appended one fresh reading")
  exit(0)
}
press("Use My Mac")
pause(1)
func confirmCount(_ count: Int) {
  for _ in 0..<30 {
    pause(0.3)
    let names = elements().map { $0.0 }
    if names.contains("Scan complete") && names.contains(where: { $0.hasPrefix("\(count) files") }) {
      print("Verified generated scope with", count, "files")
      exit(0)
    }
  }
  print("Count missing", elements().prefix(16).map { $0.0 })
  exit(1)
}
if mode == "migrated" {
  require(elements().contains { $0.0.contains("Fixture") }, "saved location missing")
  press(elements().contains { $0.0 == "Rescan" } ? "Rescan" : "Start scan")
  confirmCount(3)
}
if mode == "reopen" {
  require(elements().contains { $0.0.contains("Fixture") }, "saved location missing")
  print("Relaunch found saved Fixture")
  exit(0)
}
key(31, .maskCommand) // Command-O opens the modal panel asynchronously.
pause(2)
key(5, [.maskCommand, .maskShift])
pause(1)
NSPasteboard.general.clearContents()
NSPasteboard.general.setString(folder, forType: .string)
key(9, .maskCommand)
pause(1)
key(36)
pause(2)
let labels = elements().map { $0.0 }
print("picker", labels.suffix(24))
// A large scan may still be running after the panel closes. Recognize
// acceptance separately from completion. The trial below still checks every count.
func scanAccepted(_ names: [String], allowProgress: Bool) -> Bool {
  guard names.contains("Scan scope · Fixture"), !names.contains("Allow access") else { return false }
  return names.contains("Scan complete")
    || (allowProgress && names.contains("Scanning…") && names.contains("Stop scan"))
}
let runningFixture = ["Scan scope · Fixture", "Scanning…", "Stop scan"]
precondition(scanAccepted(runningFixture, allowProgress: true))
precondition(!scanAccepted(runningFixture, allowProgress: false))
precondition(!scanAccepted(["Scan scope · Other", "Scanning…", "Stop scan"], allowProgress: true))
precondition(!scanAccepted(runningFixture + ["Allow access"], allowProgress: true))
let accepted = scanAccepted(labels, allowProgress: mode == nil)
require(accepted || (labels.contains(where: { $0.contains("Fixture") }) && labels.contains("Allow access")), "picker scope not verified")
if mode == "mixed" {
  if !accepted { key(36) }
  for expected in ["16 bytes in 3 files", "17 bytes in 4 files"] {
    if expected.hasPrefix("17 ") {
      let marker = URL(fileURLWithPath: folder).appendingPathComponent("marker.txt")
      try Data([1]).write(to: marker, options: .withoutOverwriting)
      press("Rescan")
    }
    var matched = false
    for _ in 0..<40 {
      pause(0.25)
      let names = elements().map { $0.0 }
      if names.contains("Scan complete") && names.contains(expected) && !names.contains("Review") {
        matched = true
        break
      }
    }
    if !matched { print("Mixed UI", elements().prefix(35).map { $0.0 }); exit(1) }
    print("Verified signed", expected)
  }
  exit(0)
}
if mode == "grant" {
  if !accepted { key(36) }
  confirmCount(2)
}
if mode == "recover" {
  let file = CommandLine.arguments[3]
  let path = folder + "/" + file
  func labelsNow() -> [String] { elements().map { $0.0 } }
  func check(_ ok: Bool) {
    if !ok { print("Recovery UI", labelsNow().suffix(35)); exit(1) }
  }
  if !accepted { key(36) }
  pause(3)
  check(labelsNow().contains("Scan complete") && labelsNow().contains { $0.contains("2 files") })
  press("Large files")
  pause(1)
  if labelsNow().contains("Find files") { press("Find files") }
  pause(2)
  let options = Set(labelsNow().filter { $0.hasPrefix("Include " + file + ", ") && $0.hasSuffix(", " + folder + " in cleanup") })
  check(options.count == 1)
  press(options.first!)
  pause(1)
  press("Done")
  pause(1)
  func review() {
    press("Review")
    pause(1)
    let names = labelsNow()
    let rows = Set(names.filter { $0.hasPrefix("Remove from plan, ") })
    check(names.contains(path) && rows.count == 1 && rows.first!.hasPrefix("Remove from plan, " + file + ", "))
  }
  review()
  press("Cancel")
  pause(1)
  check(Set(try FileManager.default.contentsOfDirectory(atPath: folder)) == [file, "keep.txt"])
  print("Cancelled with both files present")
  review()
  press("Check plan")
  pause(2)
  check(labelsNow().contains("Checks passed. No files changed.") && labelsNow().contains(path))
  let move = elements().filter { $0.0 == "Move to Trash" }
  check(move.count == 1 && apps[0].isActive)
  _ = AXUIElementPerformAction(move[0].1, kAXPressAction as CFString)
  pause(3)
  print("Receipt", labelsNow().suffix(20))
  check(!FileManager.default.fileExists(atPath: path))
  check(labelsNow().contains { $0.hasPrefix("Moved to Trash, ") && $0.hasSuffix(", " + path) })
  if CommandLine.arguments.last == "reveal" {
    let reveal = labelsNow().filter { $0.hasPrefix("Show in Trash: " + file + ",") }
    check(reveal.count == 1)
    press(reveal[0])
    pause(2)
    exit(0)
  }
  press("Done")
  pause(1)
  check(!labelsNow().contains("Cleanup receipt"))
  exit(0)
}
let before = metrics()
var peak: Int64 = -1
for trial in 0...9 {
  let start = ProcessInfo.processInfo.systemUptime
  if trial == 0 {
    if !accepted { key(36) }
  } else {
    let marker = URL(fileURLWithPath: folder).appendingPathComponent("refresh-\(trial).txt")
    try Data([1]).write(to: marker, options: .withoutOverwriting)
    press("Rescan")
  }
  var complete = false
  for _ in 0..<160 {
    pause(0.15)
    peak = max(peak,metrics().2)
    let names = elements().map { $0.0 }
    if names.contains("Scan complete") && names.contains(where: { $0.contains("100,00\(trial) files") }) {
      complete = true
      break
    }
  }
  if !complete { print("UI", elements().prefix(30).map { $0.0 }); exit(1) }
  print("Signed fixture",trial,"elapsed including AX",ProcessInfo.processInfo.systemUptime-start)
}
let after = metrics()
print("sampled peak RSS bytes",peak,"CPU ticks",after.1 > before.1 && before.1 >= 0 ? after.1-before.1 : -1,
      "energy nJ",before.0 > 0 && after.0 > before.0 ? String(after.0-before.0) : "unavailable")
