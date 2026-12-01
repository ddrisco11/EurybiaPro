import SwiftUI

struct TrainingView: View {
    @EnvironmentObject var w: Workspace
    @State private var name = ""
    @State private var epochs = 25
    @State private var batch = 4
    @State private var size = 640
    func count(_ split: String) -> Int { w.project?.images.filter { $0.reviewed && $0.split == split }.count ?? 0 }
    var ready: Bool { w.mlReady && !w.selectedModelID.isEmpty && count("train") > 0 && count("val") > 0 && !w.busy }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 25) {
                PageHeading(eyebrow: "Adapt to your corner of the ocean", title: "Fine-tune a model", subtitle: "Turn reviewed annotations into a checkpoint trained for your survey.")
                HStack(alignment: .top, spacing: 20) {
                    Surface {
                        VStack(alignment: .leading, spacing: 20) {
                            Eyebrow(text: "Training recipe")
                            Text("Start from a checkpoint").font(.system(size: 21, weight: .semibold))
                            ModelPicker()
                            TextField("Run name (optional)", text: $name).textFieldStyle(.roundedBorder)
                            Divider()
                            Stepper("Epochs: \(epochs)", value: $epochs, in: 1...500).font(.system(size: 14))
                            Text("25 epochs is a starting point. Review validation results before a longer run.").font(.system(size: 13)).foregroundStyle(Ocean.secondary)
                            Picker("Batch size", selection: $batch) { ForEach([1,2,4,8,16,32,64], id: \.self) { Text("\($0)").tag($0) } }
                            Picker("Image size", selection: $size) { ForEach([320,640,960,1280], id: \.self) { Text("\($0) px").tag($0) } }
                            HStack { Text("Compute"); Spacer(); Pill(text: w.device == "mps" ? "Apple Silicon · MPS" : w.device == "cpu" ? "CPU" : "CUDA · GPU 0") }.font(.system(size: 14))
                            Divider()
                            Button { w.startTraining(name: name, epochs: epochs, batch: batch, size: size) } label: { Label("Start fine-tuning", systemImage: "play.fill") }.buttonStyle(PrimaryButtonStyle()).disabled(!ready)
                            if !ready && !w.busy { Text("Install a model, set up ML, and confirm at least one training and validation image to begin.").font(.system(size: 13)).foregroundStyle(Ocean.secondary) }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }.frame(maxWidth: 530)
                    VStack(spacing: 18) {
                        Surface {
                            VStack(alignment: .leading, spacing: 16) {
                                Eyebrow(text: "Dataset readiness")
                                Text(w.project?.name ?? "No project open").font(.system(size: 19, weight: .semibold))
                                splitRow("Training", detail: "Learns from these frames", value: count("train"))
                                splitRow("Validation", detail: "Selects the best checkpoint", value: count("val"))
                                splitRow("Test", detail: "Reserved for comparison", value: count("test"))
                                Text("Only confirmed images are included. Duplicate image content is rejected before a run.").font(.system(size: 13)).foregroundStyle(Ocean.secondary)
                                Button("Export reviewed YOLO dataset") { w.exportDataset() }.buttonStyle(SecondaryButtonStyle()).disabled(w.project == nil || w.reviewedCount == 0 || w.busy)
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }
                        Surface {
                            VStack(alignment: .leading, spacing: 11) {
                                Label("A reproducible starting point", systemImage: "checkmark.shield").font(.system(size: 14, weight: .semibold))
                                Text("Runs save a frozen dataset, class map, seed, settings, and parent checkpoint hash. Completed weights appear in your library.").font(.system(size: 14)).foregroundStyle(Ocean.secondary)
                                Text("Small datasets are useful for testing the workflow; they do not establish scientific model quality.").font(.system(size: 12)).foregroundStyle(Ocean.secondary)
                            }
                        }
                    }.frame(maxWidth: .infinity)
                }
                if w.busy { ActivityPanel() }
                Eyebrow(text: "Completed training runs")
                let runs = w.runs.filter { $0["kind"] as? String == "train" }
                if runs.isEmpty {
                    Surface { Text("Your first completed training run will appear here, together with its dataset fingerprint and checkpoint.").font(.system(size: 14)).foregroundStyle(Ocean.secondary).frame(maxWidth: .infinity, alignment: .leading) }
                }
                ForEach(runs.indices, id: \.self) { i in
                    Surface(padding: 18) {
                        let run = runs[i]
                        let model = run["model"] as? [String: Any] ?? [:]
                        HStack {
                            Image(systemName: "checkmark.seal.fill").foregroundStyle(Ocean.teal)
                            VStack(alignment: .leading, spacing: 4) { Text(model["name"] as? String ?? "Fine-tune").font(.system(size: 15, weight: .semibold)); Text(run["id"] as? String ?? "").font(.system(size: 12, design: .monospaced)).foregroundStyle(Ocean.secondary) }
                            Spacer()
                            Button("Use checkpoint") { w.selectedModelID = model["id"] as? String ?? ""; w.tab = .annotate }.buttonStyle(SecondaryButtonStyle())
                        }
                    }
                }
            }.padding(30)
        }
    }
    func splitRow(_ title: String, detail: String, value: Int) -> some View {
        HStack { VStack(alignment: .leading, spacing: 3) { Text(title).font(.system(size: 14, weight: .medium)); Text(detail).font(.system(size: 12)).foregroundStyle(Ocean.secondary) }; Spacer(); Text("\(value)").font(.system(size: 24, weight: .semibold, design: .rounded)).foregroundStyle(value > 0 ? Ocean.teal : Ocean.secondary) }
    }
}

struct ActivityPanel: View {
    @EnvironmentObject var w: Workspace
    var body: some View {
        Surface {
            VStack(alignment: .leading, spacing: 13) {
                HStack { Text(w.status).font(.system(size: 14, weight: .semibold)); Spacer(); if w.busy { Button("Cancel") { w.cancel() }.buttonStyle(SecondaryButtonStyle()) } }
                if w.busy { ProgressView(value: w.progress) }
                if !w.log.isEmpty { ScrollView { Text(w.log).font(.system(size: 11, design: .monospaced)).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding(12) }.frame(height: 150).background(Ocean.paper, in: RoundedRectangle(cornerRadius: 8)) }
            }
        }
    }
}
