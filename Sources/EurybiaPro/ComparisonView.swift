import SwiftUI

struct ComparisonView: View {
    @EnvironmentObject var w: Workspace
    @State private var size = 640
    @State private var reportID = ""
    var reports: [[String: Any]] { w.runs.filter { $0["kind"] as? String == "compare" } }
    var report: [String: Any]? { reports.first { $0["id"] as? String == reportID } ?? reports.first }
    var testCount: Int { w.project?.images.filter { $0.reviewed && $0.split == "test" }.count ?? 0 }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                PageHeading(eyebrow: "Evidence over intuition", title: "Compare model performance", subtitle: "Same images. Same taxonomy. Same settings. A meaningful comparison.")
                HStack(alignment: .top, spacing: 20) {
                    Surface {
                        VStack(alignment: .leading, spacing: 17) {
                            Eyebrow(text: "Select checkpoints · 2 to 6")
                            if w.installed.isEmpty { Text("Download or fine-tune detection models to compare them here.").font(.system(size: 14)).foregroundStyle(Ocean.secondary) }
                            ForEach(w.installed) { model in
                                Toggle(isOn: Binding(get: { w.comparedIDs.contains(model.id) }, set: { enabled in if enabled { w.comparedIDs.insert(model.id) } else { w.comparedIDs.remove(model.id) } })) {
                                    VStack(alignment: .leading, spacing: 3) { Text(model.name).font(.system(size: 14, weight: .medium)); Text(model.family).font(.system(size: 12)).foregroundStyle(Ocean.secondary) }
                                }.toggleStyle(.checkbox)
                            }
                            Divider()
                            Picker("Image size", selection: $size) { ForEach([320,640,960,1280], id: \.self) { Text("\($0) px").tag($0) } }
                            Button { w.startComparison(size: size) } label: { Label("Run comparison", systemImage: "chart.bar.xaxis") }.buttonStyle(PrimaryButtonStyle()).disabled(w.comparedIDs.count < 2 || w.comparedIDs.count > 6 || testCount == 0 || !w.mlReady || w.busy)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Surface {
                        VStack(alignment: .leading, spacing: 16) {
                            Eyebrow(text: "The evaluation contract")
                            HStack(alignment: .firstTextBaseline) { Text("\(testCount)").font(.system(size: 38, weight: .semibold, design: .rounded)); Text("reviewed test frames").font(.system(size: 15)).foregroundStyle(Ocean.secondary) }
                            Text("Assign held-out images to Test in the annotation studio. Evaluation never uses the training split.").font(.system(size: 14)).foregroundStyle(Ocean.secondary)
                            Divider()
                            contract("checklist", "Identical ordered class maps are required.")
                            contract("doc.text.magnifyingglass", "Known overlap with in-app training data is rejected.")
                            contract("cpu", "Shared image size, hardware, and evaluation thresholds.")
                            Text("External pretraining overlap is unknown. Hold out whole dives or sequences where possible.").font(.system(size: 12)).foregroundStyle(Ocean.secondary)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                if w.busy { ActivityPanel() }
                if let report {
                    HStack {
                        Eyebrow(text: "Measured results")
                        Spacer()
                        Picker("Report", selection: $reportID) { Text("Latest report").tag(""); ForEach(reports.indices, id: \.self) { i in Text(reports[i]["id"] as? String ?? "Report").tag(reports[i]["id"] as? String ?? "") } }.labelsHidden().frame(maxWidth: 280)
                        Button("Export JSON") { w.exportReport(report) }.buttonStyle(SecondaryButtonStyle())
                    }
                    reportView(report)
                } else {
                    Surface {
                        EmptyState(symbol: "chart.bar.doc.horizontal", title: "Let your data decide", detail: "Run a comparison to see mAP, precision, recall, and inference time. Results will appear here once they have been measured.")
                    }
                }
            }.padding(30)
        }
    }
    func contract(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) { Image(systemName: symbol).foregroundStyle(Ocean.teal).frame(width: 20); Text(text).font(.system(size: 13)).foregroundStyle(Ocean.secondary) }
    }
    func reportView(_ report: [String: Any]) -> some View {
        let rows = (report["rows"] as? [[String: Any]] ?? []).sorted { ($0["map5095"] as? Double ?? 0) > ($1["map5095"] as? Double ?? 0) }
        let dataset = report["dataset"] as? [String: Any] ?? [:]
        let fingerprint = dataset["fingerprint"] as? String ?? ""
        return Surface {
            VStack(alignment: .leading, spacing: 18) {
                Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 16) {
                    GridRow { Text("Checkpoint"); Text("mAP 50–95"); Text("mAP 50"); Text("Precision"); Text("Recall"); Text("ms / image") }.font(.system(size: 12, weight: .semibold)).foregroundStyle(Ocean.secondary)
                    Divider().gridCellColumns(6)
                    ForEach(rows.indices, id: \.self) { i in
                        GridRow {
                            Text(rows[i]["name"] as? String ?? "Model").fontWeight(.medium)
                            metric(rows[i], "map5095").foregroundStyle(Ocean.teal)
                            metric(rows[i], "map50")
                            metric(rows[i], "precision")
                            metric(rows[i], "recall")
                            Text(String(format: "%.1f", rows[i]["inferenceMs"] as? Double ?? 0))
                        }.font(.system(size: 14)).padding(.vertical, 4)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
                Divider()
                Text("Dataset SHA-256: \(fingerprint)").font(.system(size: 11, design: .monospaced)).foregroundStyle(Ocean.secondary).textSelection(.enabled)
                Text(report["note"] as? String ?? "").font(.system(size: 12)).foregroundStyle(Ocean.secondary)
                Text("Higher mAP, precision, and recall are better. Lower inference time is faster; timing excludes image loading. Per-class AP and complete settings are included in the JSON report.").font(.system(size: 12)).foregroundStyle(Ocean.secondary)
            }
        }
    }
    func metric(_ row: [String: Any], _ key: String) -> Text { Text((row[key] as? Double ?? 0).formatted(.percent.precision(.fractionLength(1)))) }
}
