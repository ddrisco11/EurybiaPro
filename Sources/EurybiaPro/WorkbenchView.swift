import SwiftUI

struct WorkbenchView: View {
    @EnvironmentObject var w: Workspace
    var body: some View {
        HStack(spacing: 0) {
            sidebar.frame(width: 214)
            VStack(spacing: 0) {
                topbar
                Group {
                    switch w.tab {
                    case .overview: OverviewView()
                    case .annotate: AnnotateView()
                    case .library: LibraryView()
                    case .train: TrainingView()
                    case .compare: ComparisonView()
                    case .settings: SettingsView()
                    }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }.background(Ocean.paper)
        }.tint(Ocean.teal).foregroundStyle(Ocean.ink)
    }
    var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "water.waves").font(.system(size: 26, weight: .medium)).foregroundStyle(Ocean.mint)
                VStack(alignment: .leading, spacing: 1) {
                    Text("EurybiaPro").font(.system(size: 20, weight: .semibold, design: .rounded))
                    Text("OCEAN RESEARCH").font(.system(size: 9, weight: .medium)).tracking(2).foregroundStyle(.white.opacity(0.5))
                }
            }.padding(.top, 36).padding(.bottom, 36).padding(.horizontal, 20)
            Text("WORKSPACE").font(.system(size: 10, weight: .semibold)).tracking(1.8).foregroundStyle(.white.opacity(0.4)).padding(.horizontal, 23).padding(.bottom, 13)
            ForEach(WorkspaceTab.allCases.filter { $0 != .settings }) { tab in
                Button { w.tab = tab } label: {
                    HStack(spacing: 12) {
                        Image(systemName: tab.symbol).frame(width: 21)
                        Text(tab.rawValue).font(.system(size: 14, weight: w.tab == tab ? .semibold : .regular))
                        Spacer()
                    }.padding(.horizontal, 13).padding(.vertical, 13)
                        .background(w.tab == tab ? Color.white.opacity(0.11) : .clear, in: RoundedRectangle(cornerRadius: 8))
                        .foregroundStyle(w.tab == tab ? .white : .white.opacity(0.65))
                }.buttonStyle(.plain).padding(.horizontal, 10).padding(.bottom, 4)
            }
            Spacer()
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: w.mlReady ? "checkmark.shield" : "cpu").foregroundStyle(Ocean.mint)
                    Text(w.mlReady ? "Local ML ready" : "Set up local ML").font(.system(size: 12, weight: .medium))
                }
                Text(w.busy ? w.status : "Your imagery stays on your Mac.")
                    .font(.system(size: 12)).foregroundStyle(.white.opacity(0.5)).lineLimit(3)
                if w.busy {
                    ProgressView(value: w.progress).tint(Ocean.mint)
                    Button("Cancel operation") { w.cancel() }.font(.system(size: 12)).buttonStyle(.plain).foregroundStyle(Ocean.mint)
                }
            }.padding(15).background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10)).padding(13)
            Button { w.tab = .settings } label: {
                Label("Settings", systemImage: "gearshape").font(.system(size: 14)).frame(maxWidth: .infinity, alignment: .leading).padding(20)
            }.buttonStyle(.plain).foregroundStyle(.white.opacity(0.65))
            HStack { Text("OPEN SOURCE"); Spacer(); Text("v1.0") }.font(.system(size: 10, weight: .medium)).tracking(1).foregroundStyle(.white.opacity(0.3)).padding(20)
        }.foregroundStyle(.white).background(Ocean.navy)
    }
    var topbar: some View {
        HStack(spacing: 12) {
            Text(w.project?.name ?? "Research workbench").font(.system(size: 14, weight: .semibold))
            if w.project != nil { Pill(text: "Saved locally") }
            Spacer()
            Button("Open project") { w.openProject() }.buttonStyle(.plain).font(.system(size: 13)).disabled(w.busy)
            Rectangle().fill(Ocean.line).frame(width: 1, height: 19).padding(.horizontal, 6)
            Button { w.newProject() } label: { Label("New project", systemImage: "plus") }.buttonStyle(SecondaryButtonStyle()).disabled(w.busy)
        }.padding(.horizontal, 30).padding(.vertical, 15).background(.white).overlay(alignment: .bottom) { Rectangle().fill(Ocean.line).frame(height: 1) }
    }
}

struct OverviewView: View {
    @EnvironmentObject var w: Workspace
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 25) {
                PageHeading(eyebrow: "From observation to understanding", title: "A clearer view of the ocean.", subtitle: "A local workspace for marine imagery, human expertise, and better models.")
                if let image = NSImage(contentsOf: AppPaths.resources.appendingPathComponent("assets/eurybiapro-app-card.png")) {
                    Image(nsImage: image).resizable().aspectRatio(contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).stroke(Ocean.line))
                }
                HStack(spacing: 15) {
                    stat("Images", value: "\(w.project?.images.count ?? 0)", symbol: "photo.on.rectangle")
                    stat("Reviewed", value: "\(w.reviewedCount)", symbol: "checkmark.seal")
                    stat("Annotations", value: "\(w.annotationCount)", symbol: "viewfinder")
                    stat("Installed models", value: "\(w.installed.count)", symbol: "square.stack.3d.up")
                }
                HStack(alignment: .top, spacing: 16) {
                    Surface {
                        VStack(alignment: .leading, spacing: 15) {
                            Eyebrow(text: "Your next expedition")
                            Text(w.project?.name ?? "Start with your imagery").font(.system(size: 20, weight: .semibold))
                            Text("Import survey images, draw boxes, and confirm your labels. Every reviewed frame becomes a useful training example.").font(.system(size: 15)).foregroundStyle(Ocean.secondary).fixedSize(horizontal: false, vertical: true)
                            HStack {
                                Button(w.project == nil ? "Create a project" : "Continue annotating") { if w.project == nil { w.newProject() } else { w.tab = .annotate } }.buttonStyle(PrimaryButtonStyle())
                                Button("Reopen recent") { w.reopenProject() }.buttonStyle(SecondaryButtonStyle())
                            }.disabled(w.busy)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Surface {
                        VStack(alignment: .leading, spacing: 15) {
                            Eyebrow(text: "An open research loop")
                            workflow("viewfinder", "Annotate", "Your expertise is the ground truth.")
                            workflow("slider.horizontal.3", "Fine-tune", "Adapt a checkpoint to your survey.")
                            workflow("chart.bar.xaxis", "Compare", "Measure on the same held-out images.")
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }.frame(maxWidth: 365)
                }
                HStack { Text("Built for scientists. Open for everyone."); Spacer(); Link("GitHub", destination: URL(string: "https://github.com/ddrisco11/EurybiaPro")!) }.font(.system(size: 13)).foregroundStyle(Ocean.secondary)
            }.padding(30)
        }
    }
    func stat(_ label: String, value: String, symbol: String) -> some View {
        Surface(padding: 18) {
            VStack(alignment: .leading, spacing: 12) {
                HStack { Text(label).font(.system(size: 13)).foregroundStyle(Ocean.secondary); Spacer(); Image(systemName: symbol).foregroundStyle(Ocean.teal) }
                Text(value).font(.system(size: 30, weight: .semibold, design: .rounded))
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    func workflow(_ symbol: String, _ title: String, _ text: String) -> some View {
        HStack(spacing: 13) {
            Image(systemName: symbol).foregroundStyle(Ocean.teal).frame(width: 29)
            VStack(alignment: .leading, spacing: 3) { Text(title).font(.system(size: 14, weight: .semibold)); Text(text).font(.system(size: 12)).foregroundStyle(Ocean.secondary) }
        }
    }
}
