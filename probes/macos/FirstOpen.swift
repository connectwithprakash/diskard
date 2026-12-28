import Cocoa
func value(_ e: AXUIElement, _ key: String) -> CFTypeRef? {
    var v: CFTypeRef?
    AXUIElementCopyAttributeValue(e, key as CFString, &v)
    return v
}
print("Accessibility:", AXIsProcessTrusted())
for app in NSWorkspace.shared.runningApplications where app.isActive || ["Safari","Finder","CoreServicesUIAgent","Diskard"].contains(app.localizedName ?? "") {
    let name = app.localizedName ?? "?"
    var labels = [String]()
    var buttons = [String:AXUIElement]()
    func visit(_ e: AXUIElement, _ depth: Int) {
        guard depth < 15, labels.count < 100 else { return }
        let role = value(e,"AXRole") as? String
        if let t = ["AXTitle","AXDescription","AXValue"].compactMap({ value(e,$0) as? String }).first(where: { !$0.isEmpty }) {
            labels.append(String(t.prefix(110)))
            if role == "AXButton" { buttons[t] = e }
        }
        for child in value(e,"AXChildren") as? [AXUIElement] ?? [] { visit(child,depth+1) }
    }
    for win in value(AXUIElementCreateApplication(app.processIdentifier),"AXWindows") as? [AXUIElement] ?? [] { visit(win,0) }
    if name != "Safari" { print(name, labels.prefix(22)) }
    let text = labels.joined(separator:" ")
    if ["demo", "downloads"].contains(CommandLine.arguments.last ?? "") {
        guard app.bundleIdentifier == "org.diskard.Mac", app.isActive,
              text.contains("Demo Mode") else { continue }
        if CommandLine.arguments.last == "demo" || text.contains("Scan scope · Downloads") { exit(0) }
        continue
    }
    if CommandLine.arguments.last == "download" {
        if name == "Safari", text.contains("allow downloads on “release-assets.githubusercontent.com”"), let allow = buttons["Allow"] {
            AXUIElementPerformAction(allow,"AXPress" as CFString)
        }
    } else {
        if name == "CoreServicesUIAgent", text.contains("Diskard"), text.contains("downloaded from the Internet"), let open = buttons["Open"] {
            AXUIElementPerformAction(open,"AXPress" as CFString)
        }
        if app.bundleIdentifier == "org.diskard.Mac", buttons["Try Demo"] != nil, buttons["Use My Mac"] != nil { exit(0) }
    }
}
exit(CommandLine.arguments.last == "download" ? 0 : 1)
