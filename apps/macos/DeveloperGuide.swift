import SwiftUI

// Only fixed inspection commands may reach the clipboard. Scanned paths and
// names are displayed separately and never become executable arguments.
struct DeveloperGuide {
  enum Owner: String {
    case xcode = "Xcode"
    case docker = "Docker Desktop"
    var id: String { self == .xcode ? "com.apple.dt.Xcode" : "com.docker.docker" }
  }
  let check: String
  let inspection: String?
  let action: String
  let consequence: String
  let owner: Owner?

  init(
    _ check: String, _ inspection: String?, _ action: String, _ consequence: String,
    _ owner: Owner? = nil
  ) {
    self.check = check
    self.inspection = inspection
    self.action = action
    self.consequence = consequence
    self.owner = owner
  }
}

extension ArtifactGroup {
  var cleanupGuide: DeveloperGuide? {
    switch kind {
    case "ollama":
      return DeveloperGuide(
        "Confirm Ollama is using this Mac and this model store. Check the exact name and tag in Terminal.",
        "ollama list",
        "Stop using the model. In Terminal, type ollama rm followed by the exact model name and tag you chose. Run the list again to verify.",
        "Models may share layers. Removing one can free less than its listed size. You may need to download or rebuild it."
      )
    case "uv":
      return DeveloperGuide(
        "Check that uv reports the folder shown above. Stop if it differs or installs are running.",
        "uv cache dir",
        "Run uv cache prune to remove unreachable objects from that cache. Leave force options off.",
        "Pruning affects the whole cache. Active packages may keep most of these bytes in use.")
    case "pip":
      return DeveloperGuide(
        "Use the Python environment that owns this cache. Compare the reported path with the folder above.",
        "python3 -m pip cache dir",
        "If the paths match, run python3 -m pip cache list. For a package you choose, type python3 -m pip cache remove followed by its exact package name.",
        "Matching wheels may be removed for multiple versions. Downloads may be needed again. HTTP cache entries can remain."
      )
    case "rustDebug":
      return DeveloperGuide(
        "In Terminal, go to the trusted project above target/debug. Preview the affected files. Stop if any are outside this folder.",
        "cargo clean --profile dev --dry-run --verbose",
        "After builds stop, run cargo clean --profile dev from that same project only if you want to remove all previewed debug outputs.",
        "This can affect multiple workspace packages. Cargo rebuilds missing outputs. Never remove the entire target folder."
      )
    case "npm":
      return DeveloperGuide(
        "Check that the displayed _cacache folder belongs to the reported npm cache.",
        "npm config get cache",
        "For individual entries use Diskard’s Overview suggestions. To check the whole cache with npm, wait for installs to finish and run npm cache verify.",
        "Verification can discard unneeded cache data. Offline installs may need a network connection."
      )
    case "simulator":
      if name.hasSuffix("SimulatorRuntime") {
        return DeveloperGuide(
          "Check the platform and versions your projects still need.",
          nil,
          "In Xcode Settings, open Components or Platforms and remove only an unused simulator runtime.",
          "All devices using that runtime need it installed to boot. Reinstalling requires a download.",
          .xcode)
      }
      if path == "/Library/Developer/CoreSimulator"
        || path == "/System/Volumes/Data/Library/Developer/CoreSimulator"
      {
        return DeveloperGuide(
          "Check installed runtimes and running simulators in Xcode.", nil,
          "Review unused runtimes in Xcode Settings. Leave shared simulator caches and mounted images to Xcode.",
          "Removing a runtime affects every simulator that needs it. Shared files may remain.",
          .xcode)
      }
      return DeveloperGuide(
        "In Xcode, open Window → Devices and Simulators → Simulators. Check the device name, OS and identifier.",
        nil,
        "Shut down an unused simulator. Save anything you need from it before choosing Delete for that device.",
        "Deleting a simulator permanently removes its local apps and test data.", .xcode)
    case "deviceSupport":
      return DeveloperGuide(
        "Connect any devices you still debug. Check their OS versions in Xcode’s Devices and Simulators window.",
        nil,
        "Leave device support files in place if Xcode offers no matching management action. Removing a simulator will not clear physical device support.",
        "These files support debugging. This group is for inspection only.", .xcode)
    case "docker":
      return DeveloperGuide(
        "Confirm Docker Desktop is using its local engine. Check Images and Containers for dependencies.",
        nil,
        "In Images, select an unused image and review Docker’s removal prompt. Leave volumes and the virtual disk intact.",
        "Local-only images may be lost. Shared layers can remain. Opening Docker Desktop may start containers.",
        .docker)
    case "xcode", "buildLogs":
      return DeveloperGuide(
        "Match the project to this DerivedData location in Xcode Settings → Locations.", nil,
        "Open the matching project and choose Product → Clean Build Folder for the intended scheme. Keep diagnostic logs you still need.",
        "The next build takes longer. Cleaning build products may leave logs and indexes in place.",
        .xcode)
    case "hermesInstall", "hermesCache":
      return DeveloperGuide(
        "Identify the active Hermes installation and profile locally. Keep status output private.",
        "hermes status",
        "Use the matching Hermes installation’s maintenance options. If it cannot identify this exact folder as disposable, leave it in place.",
        "Installs and embedded caches may be shared. Uninstalling Hermes can affect active environments. No automatic cleanup is available."
      )
    default: return nil
    }
  }
}

struct DeveloperGuideSheet: View {
  @ObservedObject var store: Store
  let group: ArtifactGroup
  let guide: DeveloperGuide
  @Environment(\.dismiss) private var dismiss
  @State private var feedback = ""
  @State var reviewing = false

  private var canRescan: Bool {
    !store.isDemo && store.plan.items.isEmpty && store.worker == nil && !store.cleanup.running
      && !store.locations.isEmpty
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(group.title).font(.title2.bold()).lineLimit(2).truncationMode(.middle)
      ScrollView {
        VStack(alignment: .leading, spacing: 10) {
          Text(size(group.bytes) + " scanned · Space recovered depends on the tool.")
            .foregroundStyle(.secondary)
          Text(group.path).font(.callout).textSelection(.enabled)
          Divider()
          if store.isDemo {
            Label(
              "Demo Mode · Sample data only. Do not run commands on your Mac.",
              systemImage: "info.circle")
          }
          if !reviewing {
            Text("1. Check the location").font(.headline)
            Text(guide.check)
            if let command = guide.inspection, !store.isDemo {
              Text(command).font(.system(.callout, design: .monospaced))
              Button("Copy inspection command") {
                let board = NSPasteboard.general
                board.clearContents()
                feedback =
                  board.setString(command, forType: .string)
                  ? "Copied. Diskard has not run the command." : "Couldn’t copy the command."
              }
            }
          } else {
            Text("2. Review the consequences").font(.headline)
            Text(guide.consequence).foregroundStyle(.secondary)
            if store.isDemo {
              Text(
                "On a real scan, Diskard shows steps for the owning tool. No changes are made in Demo Mode."
              )
            } else {
              Text(guide.action)
            }
            if let owner = guide.owner, !store.isDemo {
              Button("Open " + owner.rawValue) {
                guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: owner.id)
                else {
                  feedback = "Couldn’t locate " + owner.rawValue + ". Check Applications."
                  return
                }
                NSWorkspace.shared.openApplication(at: url, configuration: .init()) { _, error in
                  if error != nil {
                    DispatchQueue.main.async { feedback = "Couldn’t open " + owner.rawValue + "." }
                  }
                }
              }
            }

            if !store.isDemo {
              Text("Changes outside Diskard may bypass Trash. Return here to rescan.").font(
                .callout)
            }
          }
          if !feedback.isEmpty { Text(feedback).font(.callout) }
        }.frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled)
      }.id(reviewing)
      if reviewing && !store.isDemo && !store.plan.items.isEmpty {
        Text("Your selection is preserved. Rescan is unavailable with a pending plan.").font(
          .callout)
      }
      Divider()
      HStack {
        Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
        Spacer()
        if reviewing {
          Button("Back") {
            feedback = ""
            reviewing = false
          }
          if !store.isDemo {
            Button("Rescan") {
              guard canRescan else { return }
              dismiss()
              store.scan()
            }.disabled(!canRescan)
          }
        } else {
          Button("Review steps") {
            feedback = ""
            reviewing = true
          }
          .buttonStyle(.borderedProminent)
        }
      }
    }.padding(20).frame(width: 475, height: 405)
  }
}
