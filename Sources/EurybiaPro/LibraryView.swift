import SwiftUI

struct LibraryView: View {
    @EnvironmentObject var w: Workspace
    @State private var query = ""
    @State private var filter = "All models"
    @State private var modelToDownload: ModelRecord?
    var filtered: [ModelRecord] {
        w.allModels.filter { model in
            (query.isEmpty || "\(model.name) \(model.family) \(model.domain)".localizedCaseInsensitiveContains(query)) &&
            (filter == "All models" || (filter == "Marine-trained" && model.domain == "Marine-trained") || (filter == "Installed" && w.isInstalled(model.id)) || (filter == "General-purpose" && model.domain == "General-purpose"))
        }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 23) {
                HStack(alignment: .top) {
                    PageHeading(eyebrow: "Find your starting point", title: "Model library", subtitle: "\(w.catalog.count) downloadable detection checkpoints. Install only what your research needs.")
                    Spacer()
                    Button { w.importCheckpoint() } label: { Label("Import .pt", systemImage: "square.and.arrow.down") }.buttonStyle(SecondaryButtonStyle()).disabled(w.busy)
                }
                Surface(padding: 18) {
                    HStack(alignment: .top, spacing: 15) {
                        Image(systemName: "water.waves").font(.system(size: 25)).foregroundStyle(Ocean.teal)
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Marine expertise, with provenance").font(.system(size: 16, weight: .semibold))
                            Text("Start with MBARI / FathomNet marine weights, or adapt a general COCO checkpoint to your own taxonomy. Source, license, and file size stay visible.").font(.system(size: 14)).foregroundStyle(Ocean.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                        Link("FathomNet collection", destination: URL(string: "https://huggingface.co/FathomNet")!).font(.system(size: 13, weight: .medium))
                    }
                }
                HStack(spacing: 15) {
                    HStack { Image(systemName: "magnifyingglass").foregroundStyle(Ocean.secondary); TextField("Search models, families, or domains", text: $query).textFieldStyle(.plain) }.padding(11).background(.white, in: RoundedRectangle(cornerRadius: 8)).overlay(RoundedRectangle(cornerRadius: 8).stroke(Ocean.line))
                    Picker("Filter", selection: $filter) { ForEach(["All models", "Marine-trained", "General-purpose", "Installed"], id: \.self) { Text($0).tag($0) } }.labelsHidden().frame(width: 175)
                    Text("\(filtered.count) models").font(.system(size: 13)).foregroundStyle(Ocean.secondary)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 305), spacing: 16)], alignment: .leading, spacing: 16) {
                    ForEach(filtered) { model in modelCard(model) }
                }
                if filtered.isEmpty { EmptyState(symbol: "magnifyingglass", title: "No matching models", detail: "Try another family or install your own checkpoint.") }
                Text("Downloads need internet. Installed models run locally. Checkpoint files can execute code when loaded; import only weights you trust. Upstream weights retain their own licenses.").font(.system(size: 12)).foregroundStyle(Ocean.secondary)
            }.padding(30)
        }.confirmationDialog("Download this checkpoint?", isPresented: Binding(get: { modelToDownload != nil }, set: { if !$0 { modelToDownload = nil } }), titleVisibility: .visible) {
            if let model = modelToDownload {
                Button("Download \(model.sizeText)") { w.download(model); modelToDownload = nil }
            }
            Button("Cancel", role: .cancel) { modelToDownload = nil }
        } message: {
            if let model = modelToDownload { Text("\(model.name) · \(model.license)\nFrom \(model.family). It will be stored locally. By downloading, you accept the source model’s license.") }
        }
    }
    func modelCard(_ model: ModelRecord) -> some View {
        Surface(padding: 20) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: model.domain == "Marine-trained" ? "fish" : "cube.transparent").font(.system(size: 24)).foregroundStyle(Ocean.teal).frame(width: 42, height: 42).background(Ocean.teal.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                    Spacer()
                    Pill(text: w.isInstalled(model.id) ? "Installed" : model.domain, color: model.domain == "General-purpose" ? Ocean.secondary : Ocean.teal)
                }
                Text(model.name).font(.system(size: 19, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                Text(model.description ?? "A locally trained detection checkpoint.").font(.system(size: 13)).foregroundStyle(Ocean.secondary).lineLimit(4).frame(height: 67, alignment: .top)
                HStack { Text(model.family); Spacer(); Text(model.sizeText) }.font(.system(size: 12)).foregroundStyle(Ocean.secondary)
                Divider()
                HStack {
                    Text(model.license).font(.system(size: 12, weight: .medium))
                    Spacer()
                    if let source = model.source, let url = URL(string: source), url.scheme == "https" { Link("Source", destination: url).font(.system(size: 12)) }
                    if w.isInstalled(model.id) {
                        Button("Use model") { w.selectedModelID = model.id; w.tab = .annotate }.buttonStyle(SecondaryButtonStyle())
                    } else {
                        Button("Download") { modelToDownload = model }.buttonStyle(PrimaryButtonStyle()).disabled(w.busy)
                    }
                }
            }
        }
    }
}
