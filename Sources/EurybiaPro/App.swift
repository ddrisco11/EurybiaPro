import SwiftUI

@main struct EurybiaProApp: App {
    @StateObject private var workspace = Workspace()
    var body: some Scene {
        WindowGroup {
            WorkbenchView().environmentObject(workspace)
                .frame(minWidth: 1180, minHeight: 760)
                .preferredColorScheme(.light)
                .alert("EurybiaPro", isPresented: Binding(get: { workspace.alert != nil }, set: { if !$0 { workspace.alert = nil } })) {
                    Button("OK") { workspace.alert = nil }
                } message: { Text(workspace.alert ?? "") }
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Project…") { workspace.newProject() }.keyboardShortcut("n").disabled(workspace.busy)
                Button("Open Project…") { workspace.openProject() }.keyboardShortcut("o").disabled(workspace.busy)
                Button("Save Project") { workspace.save() }.keyboardShortcut("s")
                Button("Import Images…") { workspace.importImages() }.keyboardShortcut("i").disabled(workspace.project == nil || workspace.busy)
            }
        }
    }
}
