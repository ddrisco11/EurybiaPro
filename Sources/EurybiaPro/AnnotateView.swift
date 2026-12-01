import SwiftUI

struct AnnotateView: View {
    @EnvironmentObject var w: Workspace
    @State private var confidence = 0.25
    @State private var newLabel = ""
    @State private var drawing = true
    @State private var showBoxes = true
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top) {
                PageHeading(eyebrow: "Human expertise, assisted by AI", title: "Annotation studio", subtitle: "Draw, inspect, and confirm. You make the final call.")
                Spacer()
                Button { w.importImages() } label: { Label("Import images", systemImage: "plus") }.buttonStyle(PrimaryButtonStyle()).disabled(w.project == nil || w.busy)
            }
            if w.project == nil {
                Surface {
                    VStack { EmptyState(symbol: "folder.badge.plus", title: "Give your survey a home", detail: "Create or open a project to keep images, labels, and dataset splits together."); Button("Create project") { w.newProject() }.buttonStyle(PrimaryButtonStyle()) }.padding(.bottom, 30)
                }
                Spacer()
            } else {
                HStack(spacing: 0) {
                    imageList.frame(width: 174)
                    VStack(spacing: 0) {
                        HStack {
                            Picker("Tool", selection: $drawing) {
                                Label("Box", systemImage: "rectangle.dashed").tag(true)
                                Label("Select", systemImage: "cursorarrow").tag(false)
                            }.pickerStyle(.segmented).frame(width: 175).labelsHidden()
                            Toggle("Boxes", isOn: $showBoxes).toggleStyle(.checkbox).font(.system(size: 12))
                            Spacer()
                            Text(w.selectedImage?.name ?? "No image selected").font(.system(size: 12)).lineLimit(1)
                        }.padding(12).background(.white)
                        AnnotationCanvas(drawing: drawing, showBoxes: showBoxes)
                        HStack {
                            Text(drawing ? "Drag to draw a box · coordinates are normalized to the image" : "Click a box to select · edit its label in the inspector")
                            Spacer()
                        }.font(.system(size: 11)).foregroundStyle(Ocean.secondary).padding(12).background(.white)
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                    inspector.frame(width: 249)
                }.clipShape(RoundedRectangle(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).stroke(Ocean.line))
            }
        }.padding(26)
    }
    var imageList: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack { Eyebrow(text: "Frames"); Spacer(); Text("\(w.project?.images.count ?? 0)").font(.system(size: 12)).foregroundStyle(Ocean.secondary) }.padding(14)
            Divider()
            ScrollView {
                LazyVStack(spacing: 5) {
                    ForEach(w.project?.images ?? []) { image in
                        Button { w.selectImage(image.id) } label: {
                            VStack(alignment: .leading, spacing: 7) {
                                if let root = w.projectURL?.deletingLastPathComponent(), let thumb = NSImage(contentsOf: root.appendingPathComponent(image.filePath)) {
                                    Image(nsImage: thumb).resizable().aspectRatio(contentMode: .fit).frame(height: 80).frame(maxWidth: .infinity).background(Ocean.navy).clipShape(RoundedRectangle(cornerRadius: 5))
                                }
                                Text(image.name).font(.system(size: 11, weight: .medium)).lineLimit(1)
                                HStack { Text(image.split.uppercased()); Spacer(); Image(systemName: image.reviewed ? "checkmark.circle.fill" : "circle.dashed") }.font(.system(size: 10)).foregroundStyle(image.reviewed ? Ocean.teal : Ocean.secondary)
                            }.padding(9).background(w.selectedImageID == image.id ? Ocean.teal.opacity(0.09) : .clear, in: RoundedRectangle(cornerRadius: 8))
                        }.buttonStyle(.plain)
                    }
                }.padding(6)
                if w.project?.images.isEmpty == true { Text("Import JPG, PNG, or TIFF survey images.").font(.system(size: 12)).foregroundStyle(Ocean.secondary).padding(15) }
            }
        }.background(.white).overlay(alignment: .trailing) { Rectangle().fill(Ocean.line).frame(width: 1) }
    }
    var inspector: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Eyebrow(text: "Inspector")
                VStack(alignment: .leading, spacing: 9) {
                    Text("Annotation label").font(.system(size: 14, weight: .semibold))
                    Picker("Annotation label", selection: $w.activeLabel) { ForEach(w.project?.labels ?? [], id: \.self) { Text($0).tag($0) } }.labelsHidden().frame(maxWidth: .infinity)
                    HStack {
                        TextField("Add a class", text: $newLabel).textFieldStyle(.roundedBorder).onSubmit { addLabel() }
                        Button { addLabel() } label: { Image(systemName: "plus") }.disabled(newLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    if let box = w.selectedImage?.annotations.first(where: { $0.id == w.selectedAnnotationID }) {
                        Text("Selected: \(box.label)").font(.system(size: 12)).foregroundStyle(Ocean.secondary)
                        HStack {
                            Button("Apply label") { w.relabelSelected(w.activeLabel) }
                            Button(role: .destructive) { w.deleteSelectedBox() } label: { Image(systemName: "trash") }
                        }.font(.system(size: 12))
                    }
                }
                Divider()
                VStack(alignment: .leading, spacing: 10) {
                    Text("Model assistance").font(.system(size: 14, weight: .semibold))
                    ModelPicker().labelsHidden()
                    HStack { Text("Confidence"); Spacer(); Text(confidence.formatted(.percent.precision(.fractionLength(0)))) }.font(.system(size: 12)).foregroundStyle(Ocean.secondary)
                    Slider(value: $confidence, in: 0.05...0.95, step: 0.05)
                    Button("Suggest annotations") { w.suggest(confidence: confidence) }.buttonStyle(PrimaryButtonStyle()).disabled(!w.mlReady || w.selectedModelID.isEmpty || w.currentImageURL == nil || w.busy)
                    if !w.proposals.isEmpty {
                        Text("\(w.proposals.count) suggestions in coral. Inspect, accept, then confirm.").font(.system(size: 12)).foregroundStyle(Ocean.secondary)
                        HStack { Button("Accept all") { w.acceptProposals() }; Button("Discard") { w.proposals = [] } }.font(.system(size: 12))
                    }
                }
                Divider()
                VStack(alignment: .leading, spacing: 9) {
                    Text("Dataset split").font(.system(size: 14, weight: .semibold))
                    Picker("Dataset split", selection: Binding(get: { w.selectedImage?.split ?? "train" }, set: { value in w.updateImage { $0.split = value } })) {
                        Text("Training").tag("train"); Text("Validation").tag("val"); Text("Test · held out").tag("test")
                    }.labelsHidden().disabled(w.selectedImage == nil)
                    Text("Keep images from the same dive or sequence in one split to reduce leakage.").font(.system(size: 12)).foregroundStyle(Ocean.secondary)
                }
                Divider()
                HStack { Text("\(w.selectedImage?.annotations.count ?? 0) annotations").font(.system(size: 13, weight: .semibold)); Spacer() }
                ForEach(w.selectedImage?.annotations ?? []) { box in
                    Button { w.selectedAnnotationID = box.id; w.activeLabel = box.label; drawing = false } label: {
                        HStack { Image(systemName: "rectangle").foregroundStyle(Ocean.teal); Text(box.label).lineLimit(1); Spacer(); if let confidence = box.confidence { Text(confidence.formatted(.percent.precision(.fractionLength(0)))).foregroundStyle(Ocean.secondary) } }.font(.system(size: 12)).padding(8).background(w.selectedAnnotationID == box.id ? Ocean.teal.opacity(0.08) : Ocean.paper, in: RoundedRectangle(cornerRadius: 5))
                    }.buttonStyle(.plain)
                }
                Button { w.confirmImage() } label: { Label(w.selectedImage?.reviewed == true ? "Reviewed" : "Confirm reviewed", systemImage: "checkmark.seal") }.buttonStyle(PrimaryButtonStyle()).disabled(w.selectedImage == nil || !w.proposals.isEmpty || w.busy)
                Text("Confirm empty frames too: they are valuable negative examples.").font(.system(size: 12)).foregroundStyle(Ocean.secondary)
            }.padding(17)
        }.background(.white).overlay(alignment: .leading) { Rectangle().fill(Ocean.line).frame(width: 1) }
    }
    func addLabel() { w.addLabel(newLabel); newLabel = "" }
}

struct AnnotationCanvas: View {
    @EnvironmentObject var w: Workspace
    var drawing: Bool
    var showBoxes: Bool
    @State private var start: CGPoint?
    @State private var end: CGPoint?
    var body: some View {
        GeometryReader { geo in
            if let url = w.currentImageURL, let image = NSImage(contentsOf: url) {
                let fit = fitted(image.size, in: geo.size)
                ZStack(alignment: .topLeading) {
                    Ocean.navy
                    Image(nsImage: image).resizable().frame(width: fit.width, height: fit.height).position(x: fit.midX, y: fit.midY)
                    if showBoxes {
                        ForEach(w.selectedImage?.annotations ?? []) { box in
                            boxView(box, fit: fit, color: Ocean.mint, selected: box.id == w.selectedAnnotationID)
                                .onTapGesture { if !drawing { w.selectedAnnotationID = box.id; w.activeLabel = box.label } }
                        }
                        ForEach(w.proposals) { box in boxView(box, fit: fit, color: Ocean.coral, selected: false).allowsHitTesting(false) }
                    }
                    if drawing {
                        Color.clear.contentShape(Rectangle()).gesture(DragGesture(minimumDistance: 2).onChanged { value in
                            guard !w.busy, fit.contains(value.startLocation) else { return }
                            start = value.startLocation; end = clamp(value.location, fit)
                        }.onEnded { _ in
                            if let a = start, let b = end {
                                let r = CGRect(x: (min(a.x,b.x)-fit.minX)/fit.width, y: (min(a.y,b.y)-fit.minY)/fit.height, width: abs(b.x-a.x)/fit.width, height: abs(b.y-a.y)/fit.height)
                                if r.width * fit.width > 5 && r.height * fit.height > 5 { w.addBox(r) }
                            }
                            start = nil; end = nil
                        })
                    }
                    if let a = start, let b = end {
                        Rectangle().stroke(Ocean.mint, style: StrokeStyle(lineWidth: 2, dash: [5])).background(Ocean.mint.opacity(0.1)).frame(width: abs(a.x-b.x), height: abs(a.y-b.y)).position(x: (a.x+b.x)/2, y: (a.y+b.y)/2).allowsHitTesting(false)
                    }
                }.clipped()
            } else {
                ZStack { Ocean.navy; VStack(spacing: 17) { Image(systemName: "photo.on.rectangle.angled").font(.system(size: 44, weight: .ultraLight)); Text("Your next discovery starts here").font(.system(size: 19, weight: .medium)); Text("Import imagery to begin annotating.").font(.system(size: 14)).foregroundStyle(.white.opacity(0.55)) }.foregroundStyle(.white.opacity(0.8)) }
            }
        }
    }
    func fitted(_ image: CGSize, in size: CGSize) -> CGRect {
        let scale = min((size.width-32)/max(image.width,1), (size.height-32)/max(image.height,1))
        let w = image.width * scale, h = image.height * scale
        return CGRect(x: (size.width-w)/2, y: (size.height-h)/2, width: w, height: h)
    }
    func clamp(_ point: CGPoint, _ rect: CGRect) -> CGPoint { CGPoint(x: min(max(point.x, rect.minX), rect.maxX), y: min(max(point.y, rect.minY), rect.maxY)) }
    func boxView(_ box: Annotation, fit: CGRect, color: Color, selected: Bool) -> some View {
        let x = fit.minX + box.x * fit.width, y = fit.minY + box.y * fit.height
        return Rectangle().stroke(color, style: StrokeStyle(lineWidth: selected ? 3 : 1.5, dash: box.origin == "manual" ? [] : [6,3]))
            .background(color.opacity(selected ? 0.14 : 0.04)).contentShape(Rectangle())
            .overlay(alignment: .topLeading) { Text(box.label).font(.system(size: 11, weight: .semibold)).foregroundStyle(Ocean.navy).padding(.horizontal, 6).padding(.vertical, 3).background(color).offset(y: -21).fixedSize() }
            .frame(width: box.width*fit.width, height: box.height*fit.height).position(x: x + box.width*fit.width/2, y: y + box.height*fit.height/2)
    }
}
