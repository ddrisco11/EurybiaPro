import SwiftUI

enum Ocean {
    static let navy = Color(red: 0.055, green: 0.145, blue: 0.20)
    static let teal = Color(red: 0.04, green: 0.46, blue: 0.47)
    static let mint = Color(red: 0.54, green: 0.82, blue: 0.77)
    static let paper = Color(red: 0.95, green: 0.97, blue: 0.975)
    static let ink = Color(red: 0.11, green: 0.20, blue: 0.26)
    static let secondary = Color(red: 0.38, green: 0.44, blue: 0.48)
    static let line = Color(red: 0.85, green: 0.90, blue: 0.91)
    static let coral = Color(red: 0.91, green: 0.43, blue: 0.36)
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 14, weight: .semibold))
            .padding(.horizontal, 17).padding(.vertical, 11)
            .foregroundStyle(.white)
            .background(Ocean.teal.opacity(enabled ? (configuration.isPressed ? 0.75 : 1) : 0.35), in: RoundedRectangle(cornerRadius: 8))
    }
}
struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 14, weight: .medium))
            .padding(.horizontal, 14).padding(.vertical, 10)
            .foregroundStyle(Ocean.ink.opacity(enabled ? 1 : 0.35))
            .background(.white.opacity(configuration.isPressed ? 0.6 : 1), in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Ocean.line))
    }
}
struct Surface<Content: View>: View {
    var padding: CGFloat = 22
    @ViewBuilder var content: Content
    var body: some View {
        content.padding(padding).background(.white, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Ocean.line.opacity(0.8)))
    }
}
struct Eyebrow: View {
    var text: String
    var body: some View { Text(text.uppercased()).font(.system(size: 12, weight: .semibold)).tracking(1.8).foregroundStyle(Ocean.secondary) }
}
struct Pill: View {
    var text: String
    var color = Ocean.teal
    var body: some View { Text(text).font(.system(size: 12, weight: .medium)).padding(.horizontal, 9).padding(.vertical, 5).foregroundStyle(color).background(color.opacity(0.09), in: Capsule()) }
}
struct PageHeading: View {
    var eyebrow: String
    var title: String
    var subtitle: String
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Eyebrow(text: eyebrow)
            Text(title).font(.system(size: 31, weight: .semibold, design: .rounded)).tracking(-0.8).foregroundStyle(Ocean.ink)
            Text(subtitle).font(.system(size: 15)).foregroundStyle(Ocean.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}
struct EmptyState: View {
    var symbol: String
    var title: String
    var detail: String
    var body: some View {
        VStack(spacing: 13) {
            Image(systemName: symbol).font(.system(size: 35, weight: .light)).foregroundStyle(Ocean.teal).padding(20).background(Ocean.teal.opacity(0.07), in: RoundedRectangle(cornerRadius: 18))
            Text(title).font(.system(size: 21, weight: .semibold)).foregroundStyle(Ocean.ink)
            Text(detail).font(.system(size: 15)).foregroundStyle(Ocean.secondary).multilineTextAlignment(.center).frame(maxWidth: 410)
        }.frame(maxWidth: .infinity).padding(38)
    }
}

struct ModelPicker: View {
    @EnvironmentObject var workspace: Workspace
    var body: some View {
        Picker("Checkpoint", selection: $workspace.selectedModelID) {
            Text("Choose an installed model").tag("")
            ForEach(workspace.installed) { model in Text(model.name).tag(model.id) }
        }.font(.system(size: 14)).pickerStyle(.menu)
    }
}
