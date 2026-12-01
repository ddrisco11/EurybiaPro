import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var w: Workspace
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                PageHeading(eyebrow: "Your Mac, your research", title: "Workspace settings", subtitle: "Control local compute and inspect the work behind every result.")
                Surface {
                    VStack(alignment: .leading, spacing: 17) {
                        HStack { Text("Machine learning environment").font(.system(size: 20, weight: .semibold)); Spacer(); Pill(text: w.mlReady ? "Ready" : "Setup required", color: w.mlReady ? Ocean.teal : Ocean.coral) }
                        Text("The annotation studio works without ML packages. To enable prediction and training, run scripts/setup-ml.sh from the repository with Python 3.12. It creates a separate environment in Application Support.").font(.system(size: 14)).foregroundStyle(Ocean.secondary)
                        Text("Python executable").font(.system(size: 14, weight: .medium))
                        TextField("Absolute path to Python", text: $w.pythonPath).textFieldStyle(.roundedBorder).font(.system(size: 13, design: .monospaced))
                        Picker("Compute device", selection: $w.device) { Text("CPU · compatible default").tag("cpu"); Text("Apple Silicon · Metal (MPS)").tag("mps"); Text("CUDA · GPU 0").tag("0") }.frame(maxWidth: 400)
                        Text("Choose MPS on Apple Silicon for acceleration. Use a smaller batch if you run out of memory. Device errors are surfaced in the job log.").font(.system(size: 13)).foregroundStyle(Ocean.secondary)
                        Button("Save and check environment") { w.configure() }.buttonStyle(PrimaryButtonStyle()).disabled(w.busy)
                    }
                }
                Surface {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Local storage & open science").font(.system(size: 20, weight: .semibold))
                        Text("Projects contain copied source images and a portable project.json. Models, frozen run datasets, checkpoints, and logs stay in your Mac’s Application Support folder. No account is required.").font(.system(size: 14)).foregroundStyle(Ocean.secondary)
                        Text(AppPaths.home.path).font(.system(size: 12, design: .monospaced)).textSelection(.enabled)
                        HStack {
                            Button("Open data folder") { w.revealData() }.buttonStyle(SecondaryButtonStyle())
                            Button("Refresh library") { w.reloadLocalRecords() }.buttonStyle(SecondaryButtonStyle())
                            Link("Source & documentation", destination: URL(string: "https://github.com/ddrisco11/EurybiaPro")!)
                        }
                        Text("EurybiaPro code: AGPL-3.0-or-later. Model weights and source imagery keep their original licenses. Inspired by FathomNet and BIIGLE; this is an independent project.").font(.system(size: 12)).foregroundStyle(Ocean.secondary)
                    }
                }
                Eyebrow(text: "Latest operation log")
                ActivityPanel()
            }.padding(30)
        }
    }
}
