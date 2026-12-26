import Cocoa

// Run only in a fresh hosted session. Never request an Accessibility grant.
let env = ProcessInfo.processInfo.environment
guard env["RUNNER_ENVIRONMENT"] == "github-hosted", env["GITHUB_ACTIONS"] == "true",
  env["RUNNER_OS"] == "macOS", AXIsProcessTrusted()
else { exit(2) }
let workspace = NSWorkspace.shared
func pause(_ t: Double) { RunLoop.current.run(until: Date().addingTimeInterval(t)) }
func key(_ code: CGKeyCode, _ flags: CGEventFlags = []) {
  for down in [true, false] {
    let event = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)!
    event.flags = flags
    event.post(tap: .cghidEventTap)
    pause(0.12)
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
let config = NSWorkspace.OpenConfiguration()
config.arguments = ["--sample-receipt"]
workspace.openApplication(at: app, configuration: config) { _, error in if error != nil { exit(5) }
}
pause(10)
let board = NSPasteboard.general
let vo: CGEventFlags = [.maskControl, .maskAlternate]
var outcomes = [String]()
for code: CGKeyCode in [125, 125, 126] {
  guard active() == scene else {
    print("Demo not in foreground")
    exit(6)
  }
  key(code, .maskSecondaryFn)
  pause(2)
  guard active() == scene else { exit(7) }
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
