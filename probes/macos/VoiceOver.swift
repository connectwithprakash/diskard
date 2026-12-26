import Cocoa

// Run only in a fresh hosted session. Never request an Accessibility grant.
let env = ProcessInfo.processInfo.environment
guard env["RUNNER_ENVIRONMENT"] == "github-hosted", env["GITHUB_ACTIONS"] == "true",
  env["RUNNER_OS"] == "macOS", AXIsProcessTrusted()
else { exit(2) }
let workspace = NSWorkspace.shared
func pause(_ t: Double) { RunLoop.current.run(until: Date().addingTimeInterval(t)) }
func key(_ code: CGKeyCode, _ flags: CGEventFlags = []) {
  let modifiers: [(CGKeyCode, CGEventFlags)] = [
    (55, .maskCommand), (59, .maskControl), (58, .maskAlternate), (56, .maskShift),
  ]
  var state = CGEventFlags()
  func change(_ code: CGKeyCode, _ down: Bool) {
    let event = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)!
    event.type = .flagsChanged
    event.flags = state
    event.post(tap: .cghidEventTap)
    pause(0.12)
  }
  for (m, flag) in modifiers where flags.contains(flag) {
    state.insert(flag)
    change(m, true)
  }
  for down in [true, false] {
    let event = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)!
    event.flags = flags
    event.post(tap: .cghidEventTap)
    pause(0.12)
  }
  for (m, flag) in modifiers.reversed() where flags.contains(flag) {
    state.remove(flag)
    change(m, false)
  }
}
func active() -> String { workspace.frontmostApplication?.bundleIdentifier ?? "" }
func voice() -> Bool {
  workspace.runningApplications.contains { $0.bundleIdentifier == "com.apple.VoiceOver" }
}
if !voice() {
  key(96, [.maskCommand, .maskSecondaryFn])
  pause(4)
}
if !voice() {
  workspace.open(URL(fileURLWithPath: "/System/Library/CoreServices/VoiceOver.app"))
  pause(5)
}
if active().lowercased().hasPrefix("com.apple.voiceover") {
  key(36)
  pause(4)
}
print("VoiceOver running", voice())
guard voice() else { exit(3) }
let scene = "org.diskard.Test.RCScene"
let app = URL(fileURLWithPath: FileManager.default.currentDirectoryPath + "/target/mac/RCScene.app")
guard Bundle(url: app)?.bundleIdentifier == scene else { exit(4) }
let launch = Process()
launch.executableURL = URL(fileURLWithPath: "/usr/bin/open")
launch.arguments = [
  "-n", "--stdout", FileManager.default.currentDirectoryPath + "/target/mac/vo.rows", app.path,
  "--args", "--sample-receipt",
]
try launch.run()
launch.waitUntilExit()
guard launch.terminationStatus == 0 else { exit(5) }
pause(10)
let board = NSPasteboard.general
let vo: CGEventFlags = [.maskControl, .maskAlternate]
var outcomes = [String]()
for code: CGKeyCode in [125, 125, 126] {
  guard active() == scene else {
    print("Demo not in foreground")
    exit(6)
  }
  key(code, [.maskSecondaryFn, .maskNumericPad])
  pause(2)
  guard active() == scene else { exit(7) }
  let rows = (try? String(contentsOfFile: "target/mac/vo.rows", encoding: .utf8)) ?? ""
  print(
    "Sample table index",
    rows.split(separator: "\n").last.flatMap { $0.split(separator: " ").last }.flatMap { Int($0) }
      ?? -2)
  board.clearContents()
  let previous = board.changeCount
  key(8, vo.union(.maskShift))
  pause(1)
  guard active() == scene else { exit(8) }
  let text = board.changeCount != previous ? board.string(forType: .string) ?? "" : ""
  board.clearContents()
  let status =
    text.contains("Moved to Demo Trash")
    ? "moved" : text.contains("Simulated failure") ? "failure" : "unknown"
  let hasPath = text.contains("/Sample Mac/")
  let amount = text.contains("850 MB") || text.contains("2 GB")
  print(
    "Receipt phrase", code, "present", !text.isEmpty, "status", status, "path", hasPath, "amount",
    amount)
  outcomes.append(hasPath && amount ? status : "unknown")
}
if Set(outcomes) == Set(["moved", "failure"]) && outcomes[0] == outcomes[2] {
  print("VO receipt status, sample root and amount markers matched in both directions")
} else {
  print("::warning::VoiceOver receipt not confirmed. Manual speech review required.")
}
