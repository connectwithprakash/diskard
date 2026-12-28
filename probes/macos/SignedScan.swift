import Cocoa
import Darwin

// Test-only driver for a fresh GitHub-hosted macOS account. Only generated fixtures.
func require(_ ok: Bool, _ reason: String) {
  if !ok { print("BLOCKED", reason); exit(1) }
}
require(ProcessInfo.processInfo.environment["RUNNER_ENVIRONMENT"] == "github-hosted", "disposable host")
require(AXIsProcessTrusted(), "AX access unavailable")
let folder = CommandLine.arguments[1]
require(folder.hasPrefix("/private/tmp/diskard-signed.") && folder.hasSuffix("/Fixture"), "scope")
let apps = NSRunningApplication.runningApplications(withBundleIdentifier: "org.diskard.Mac")
require(apps.count == 1 && apps[0].isActive, "foreground")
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
press("Use My Mac")
pause(1)
if CommandLine.arguments.count > 2 {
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
require(labels.contains(where: { $0.contains("Fixture") }) && labels.contains("Allow access"), "picker scope not verified")
let before = metrics()
var peak: Int64 = -1
for trial in 0...3 {
  let start = ProcessInfo.processInfo.systemUptime
  if trial == 0 {
    key(36)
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
