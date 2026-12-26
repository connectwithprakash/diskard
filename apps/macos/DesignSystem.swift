import SwiftUI

enum DiskStyle {
  static let ring: CGFloat = 132
  static let sizeColumn: CGFloat = 85
  static let gap: CGFloat = 8
  static let inset: CGFloat = 12
  static let page: CGFloat = 20
  static let radius: CGFloat = 12
  static let extensionWidth: CGFloat = 94
  static let sidebar: CGFloat = 215
}

extension View {
  func diskPanel(inset: CGFloat = DiskStyle.inset) -> some View {
    padding(inset).background(.quaternary, in: RoundedRectangle(cornerRadius: DiskStyle.radius))
  }
}

struct DiskSearch: View {
  @Binding var text: String
  let focus: FocusState<String?>.Binding
  var body: some View {
    HStack(spacing: DiskStyle.gap) {
      Image(systemName: "magnifyingglass").foregroundStyle(.secondary).accessibilityHidden(true)
      TextField("Search names or paths", text: $text)
        .textFieldStyle(.plain).focused(focus, equals: "search")
        .accessibilityLabel("Search names or paths")
      Button {
        text = ""
        focus.wrappedValue = "search"
      } label: {
        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
      }.buttonStyle(.plain).accessibilityLabel("Clear search").help("Clear search")
        .disabled(text.isEmpty).opacity(text.isEmpty ? 0 : 1).accessibilityHidden(text.isEmpty)
    }.padding(.horizontal, DiskStyle.gap).padding(.vertical, 4)
      .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 6))
      .overlay(
        RoundedRectangle(cornerRadius: 6).stroke(
          focus.wrappedValue == "search" ? Color.accentColor : Color(nsColor: .separatorColor),
          lineWidth: focus.wrappedValue == "search" ? 2 : 1
        ).allowsHitTesting(false))
  }
}

struct ShareBar: View {
  let bytes, total: UInt64
  let tint: Color
  var body: some View {
    GeometryReader { geo in
      Capsule().fill(.quaternary).overlay(alignment: .leading) {
        Capsule().fill(tint).frame(
          width: geo.size.width * min(1, CGFloat(bytes) / CGFloat(max(total, 1))))
      }
    }.frame(height: 4).accessibilityHidden(true)
  }
}

// The translucent prominent fill can fall below the body-text target on launch.
// Keep the default keyboard shortcut on the Button itself.
struct LaunchAction: View {
  let title: String
  let action: () -> Void
  var body: some View {
    Button(title, action: action)
      .buttonStyle(LaunchActionStyle()).controlSize(.large).keyboardShortcut(.defaultAction)
  }
}

private struct LaunchActionStyle: ButtonStyle {
  @Environment(\.colorScheme) private var scheme
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.isEnabled) private var enabled

  func makeBody(configuration: Configuration) -> some View {
    let dark = scheme == .dark
    let ink: Color = dark ? .black : .white
    let fill =
      dark
      ? Color(.sRGB, red: 144 / 255, green: 181 / 255, blue: 1)
      : Color(.sRGB, red: 32 / 255, green: 94 / 255, blue: 233 / 255)
    return configuration.label
      .font(.body.weight(.semibold))
      .foregroundStyle(ink)
      .padding(.horizontal, 20)
      .padding(.vertical, 7)
      .background(fill, in: Capsule())
      .overlay(Capsule().strokeBorder(ink, lineWidth: contrast == .increased ? 2 : 0))
      .contentShape(Capsule())
      .scaleEffect(configuration.isPressed ? 0.97 : 1)
      .opacity(enabled ? 1 : 0.5)
  }
}
