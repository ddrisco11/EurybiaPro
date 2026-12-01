import SwiftUI
import UniformTypeIdentifiers

@MainActor final class Workspace: ObservableObject {
    @Published var tab: WorkspaceTab = .overview
    @Published var project: ResearchProject?
    @Published var projectURL: URL?
    @Published var selectedImageID: String?
    @Published var selectedAnnotationID: String?
    @Published var activeLabel = "Fish"
    @Published var catalog: [ModelRecord] = []
    @Published var installed: [ModelRecord] = []
    @Published var selectedModelID = ""
    @Published var comparedIDs = Set<String>()
    @Published var busy = false
    @Published var status = "Ready"
    @Published var progress = 0.0
    @Published var log = ""
    @Published var alert: String?
    @Published var mlReady = false
    @Published var runs: [[String: Any]] = []
    @Published var proposals: [Annotation] = []
    @Published var proposalImageID: String?
    @Published var pythonPath = UserDefaults.standard.string(forKey: "pythonPath") ?? AppPaths.defaultPython
    @Published var device = UserDefaults.standard.string(forKey: "device") ?? "cpu"
    private var process: Process?
    private var jobFolder: URL?
    private var timer: Timer?

    init() {
        do {
            let data = try Data(contentsOf: AppPaths.resources.appendingPathComponent("backend/catalog.json"))
            catalog = try JSONDecoder().decode([ModelRecord].self, from: data)
            try FileManager.default.createDirectory(at: AppPaths.home, withIntermediateDirectories: true)
            reloadLocalRecords()
        } catch { alert = error.localizedDescription }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let workspace = self else { return }
            Task { @MainActor in workspace.pollJob() }
        }
        Task { await refreshEnvironment() }
    }

    var selectedImage: ResearchImage? { project?.images.first { $0.id == selectedImageID } }
    var currentImageURL: URL? {
        guard let image = selectedImage, let projectURL else { return nil }
        return projectURL.deletingLastPathComponent().appendingPathComponent(image.filePath)
    }
    var reviewedCount: Int { project?.images.filter(\.reviewed).count ?? 0 }
    var annotationCount: Int { project?.images.reduce(0) { $0 + $1.annotations.count } ?? 0 }
    var allModels: [ModelRecord] { catalog + installed.filter { local in !catalog.contains { $0.id == local.id } } }
    func isInstalled(_ id: String) -> Bool { installed.contains { $0.id == id } }

    func save() {
        guard let project, let projectURL else { return }
        do {
            let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(project).write(to: projectURL, options: .atomic)
            UserDefaults.standard.set(projectURL.path, forKey: "lastProject")
        } catch { alert = "Could not save project: \(error.localizedDescription)" }
    }

    func newProject() {
        let panel = NSSavePanel(); panel.title = "Create a research project"; panel.nameFieldStringValue = "Ocean survey.eurybia"; panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            guard !FileManager.default.fileExists(atPath: url.path) else { throw AppFailure(message: "Choose a new project name so existing work is preserved.") }
            try FileManager.default.createDirectory(at: url.appendingPathComponent("images"), withIntermediateDirectories: true)
            projectURL = url.appendingPathComponent("project.json")
            project = ResearchProject(name: url.deletingPathExtension().lastPathComponent)
            selectedImageID = nil; proposals = []; save(); tab = .annotate
        } catch { alert = error.localizedDescription }
    }

    func openProject() {
        let panel = NSOpenPanel(); panel.title = "Open an EurybiaPro project folder"; panel.canChooseDirectories = true; panel.canChooseFiles = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        loadProject(url.appendingPathComponent("project.json"))
    }
    func reopenProject() {
        guard let path = UserDefaults.standard.string(forKey: "lastProject") else { openProject(); return }
        loadProject(URL(fileURLWithPath: path))
    }
    private func loadProject(_ url: URL) {
        do {
            let value = try JSONDecoder().decode(ResearchProject.self, from: Data(contentsOf: url))
            guard value.schemaVersion == 1 else { throw AppFailure(message: "This project version is not supported by 1.0.") }
            guard value.images.allSatisfy({ !$0.filePath.hasPrefix("/") && !$0.filePath.split(separator: "/").contains("..") }) else { throw AppFailure(message: "Project image paths must stay inside the project folder.") }
            project = value; projectURL = url; selectedImageID = value.images.first?.id; selectedAnnotationID = nil; proposals = []
            activeLabel = value.labels.first ?? "Fish"; tab = .annotate
            UserDefaults.standard.set(url.path, forKey: "lastProject")
        } catch { alert = "Could not open project: \(error.localizedDescription)" }
    }

    func importImages() {
        guard let projectURL else { newProject(); return }
        let panel = NSOpenPanel(); panel.title = "Import survey images"; panel.allowsMultipleSelection = true; panel.allowedContentTypes = [.jpeg, .png, .tiff]
        guard panel.runModal() == .OK else { return }
        do {
            for url in panel.urls {
                guard NSImage(contentsOf: url) != nil else { throw AppFailure(message: "Cannot decode \(url.lastPathComponent).") }
                var item = ResearchImage(name: url.lastPathComponent, filePath: "")
                item.filePath = "images/\(item.id).\(url.pathExtension.lowercased())"
                try FileManager.default.copyItem(at: url, to: projectURL.deletingLastPathComponent().appendingPathComponent(item.filePath))
                project?.images.append(item)
                if selectedImageID == nil { selectedImageID = item.id }
            }
            save()
        } catch { save(); alert = error.localizedDescription }
    }

    func updateImage(_ change: (inout ResearchImage) -> Void) {
        guard let index = project?.images.firstIndex(where: { $0.id == selectedImageID }) else { return }
        change(&project!.images[index]); save()
    }
    func addBox(_ rect: CGRect) {
        let annotation = Annotation(label: activeLabel, x: rect.minX, y: rect.minY, width: rect.width, height: rect.height)
        updateImage { $0.annotations.append(annotation); $0.reviewed = false }
        selectedAnnotationID = annotation.id
    }
    func deleteSelectedBox() {
        updateImage { $0.annotations.removeAll { $0.id == selectedAnnotationID }; $0.reviewed = false }
        selectedAnnotationID = nil
    }
    func relabelSelected(_ label: String) {
        updateImage { image in
            if let i = image.annotations.firstIndex(where: { $0.id == selectedAnnotationID }) { image.annotations[i].label = label; image.reviewed = false }
        }
    }
    func addLabel(_ raw: String) {
        let label = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !label.isEmpty, project != nil else { return }
        if !(project?.labels.contains(label) ?? true) { project?.labels.append(label); save() }
        activeLabel = label
    }
    func confirmImage() { updateImage { $0.reviewed = true } }
    func acceptProposals() {
        guard proposalImageID == selectedImageID else { return }
        for box in proposals { addLabel(box.label) }
        updateImage { $0.annotations.append(contentsOf: proposals); $0.reviewed = false }
        proposals = []
    }
    func selectImage(_ id: String) { selectedImageID = id; selectedAnnotationID = nil; proposals = [] }

    func configure() {
        UserDefaults.standard.set(pythonPath, forKey: "pythonPath"); UserDefaults.standard.set(device, forKey: "device")
        Task { await refreshEnvironment() }
    }

    func runWorker(_ parameters: [String: Any]) async throws -> [String: Any] {
        guard FileManager.default.isExecutableFile(atPath: pythonPath) else { throw AppFailure(message: "Select a valid Python executable in Settings.") }
        let folder = AppPaths.home.appendingPathComponent("jobs/\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var request = parameters; request["home"] = AppPaths.home.path
        let requestURL = folder.appendingPathComponent("request.json")
        let responseURL = folder.appendingPathComponent("response.json")
        try JSONSerialization.data(withJSONObject: request).write(to: requestURL)
        let task = Process(); task.executableURL = URL(fileURLWithPath: pythonPath)
        task.arguments = [AppPaths.resources.appendingPathComponent("backend/worker.py").path, requestURL.path, responseURL.path, folder.appendingPathComponent("progress.json").path]
        var environment = ProcessInfo.processInfo.environment
        environment["PYTHONUNBUFFERED"] = "1"; environment["MPLBACKEND"] = "Agg"; environment["PYTORCH_ENABLE_MPS_FALLBACK"] = "1"
        task.environment = environment
        let logURL = folder.appendingPathComponent("worker.log")
        FileManager.default.createFile(atPath: logURL.path, contents: nil)
        let handle = try FileHandle(forWritingTo: logURL)
        task.standardOutput = handle; task.standardError = handle
        self.process = task; self.jobFolder = folder
        defer { self.process = nil; try? handle.close() }
        return try await withCheckedThrowingContinuation { continuation in
            task.terminationHandler = { process in
                do {
                    guard let data = try? Data(contentsOf: responseURL), let response = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                        throw AppFailure(message: process.terminationReason == .uncaughtSignal ? "Operation cancelled. Partial output is excluded from completed runs." : "Python stopped without a result. Open Settings to inspect the job log.")
                    }
                    guard response["ok"] as? Bool == true else { throw AppFailure(message: response["error"] as? String ?? "Worker failed. Check the job log.") }
                    continuation.resume(returning: response["result"] as? [String: Any] ?? [:])
                } catch { continuation.resume(throwing: error) }
            }
            do { try task.run() } catch { continuation.resume(throwing: error) }
        }
    }

    func perform(_ message: String, parameters: [String: Any], completion: @escaping ([String: Any]) throws -> Void = { _ in }) {
        guard !busy else { return }
        busy = true; status = message; progress = 0; log = ""
        Task {
            do { let result = try await runWorker(parameters); try completion(result); status = "Completed"; progress = 1 }
            catch { status = "Stopped"; alert = error.localizedDescription }
            pollJob(); reloadLocalRecords(); busy = false
        }
    }

    func refreshEnvironment() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do { let result = try await runWorker(["action": "status"]); mlReady = result["mlReady"] as? Bool ?? false; reloadLocalRecords() }
        catch { mlReady = false; status = "Configure Python in Settings" }
    }

    private func pollJob() {
        guard let folder = jobFolder else { return }
        if let data = try? Data(contentsOf: folder.appendingPathComponent("progress.json")), let value = try? JSONSerialization.jsonObject(with: data) as? [String: Any], busy {
            status = value["message"] as? String ?? status; progress = value["fraction"] as? Double ?? 0
        }
        if let handle = try? FileHandle(forReadingFrom: folder.appendingPathComponent("worker.log")) {
            let length = (try? handle.seekToEnd()) ?? 0
            try? handle.seek(toOffset: length > 16000 ? length - 16000 : 0)
            log = String(data: (try? handle.readToEnd()) ?? Data(), encoding: .utf8) ?? ""
            try? handle.close()
        }
    }
    func cancel() { process?.terminate(); status = "Cancelling…" }

    func reloadLocalRecords() {
        let fm = FileManager.default
        let modelFolder = AppPaths.home.appendingPathComponent("models")
        installed = ((try? fm.contentsOfDirectory(at: modelFolder, includingPropertiesForKeys: nil)) ?? []).compactMap { folder in
            guard let data = try? Data(contentsOf: folder.appendingPathComponent("model.json")), let value = try? JSONDecoder().decode(ModelRecord.self, from: data), let path = value.path, fm.fileExists(atPath: path) else { return nil }
            return value
        }.sorted { $0.name < $1.name }
        if selectedModelID.isEmpty { selectedModelID = installed.first?.id ?? "" }
        let runFolder = AppPaths.home.appendingPathComponent("runs")
        runs = ((try? fm.contentsOfDirectory(at: runFolder, includingPropertiesForKeys: nil)) ?? []).compactMap { folder in
            guard let data = try? Data(contentsOf: folder.appendingPathComponent("run.json")) else { return nil }
            return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        }.sorted { ($0["createdAt"] as? Double ?? 0) > ($1["createdAt"] as? Double ?? 0) }
    }

    func download(_ model: ModelRecord) { perform("Downloading \(model.name)", parameters: ["action": "download", "modelId": model.id]) }
    func importCheckpoint() {
        let panel = NSOpenPanel(); panel.title = "Import trusted Ultralytics detection checkpoint"; panel.allowedContentTypes = [UTType(filenameExtension: "pt") ?? .data]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        perform("Importing checkpoint", parameters: ["action": "import", "path": url.path])
    }
    func suggest(confidence: Double) {
        guard let url = currentImageURL, let imageID = selectedImageID else { return }
        perform("Running detection", parameters: ["action": "predict", "modelId": selectedModelID, "imagePath": url.path, "device": device, "confidence": confidence]) { [weak self] value in
            guard let self, self.selectedImageID == imageID else { return }
            let data = try JSONSerialization.data(withJSONObject: value["annotations"] ?? [])
            self.proposals = try JSONDecoder().decode([Annotation].self, from: data); self.proposalImageID = imageID
            self.status = "\(self.proposals.count) suggestions · review before accepting"
        }
    }
    func exportDataset() {
        guard let projectURL else { return }
        let panel = NSSavePanel(); panel.title = "Export reviewed YOLO dataset to a new folder"; panel.nameFieldStringValue = "\(project?.name ?? "Ocean") dataset"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        save(); perform("Exporting reviewed annotations", parameters: ["action": "export", "projectPath": projectURL.path, "destination": url.path])
    }
    func startTraining(name: String, epochs: Int, batch: Int, size: Int) {
        guard let projectURL else { return }
        save(); perform("Preparing fine-tune", parameters: ["action": "train", "projectPath": projectURL.path, "modelId": selectedModelID, "name": name.isEmpty ? "\(project?.name ?? "Marine") fine-tune" : name, "epochs": epochs, "batch": batch, "imageSize": size, "device": device])
    }
    func startComparison(size: Int) {
        guard let projectURL else { return }
        save(); perform("Preparing held-out comparison", parameters: ["action": "compare", "projectPath": projectURL.path, "modelIds": comparedIDs.sorted(), "imageSize": size, "device": device])
    }
    func exportReport(_ report: [String: Any]) {
        let panel = NSSavePanel(); panel.title = "Export reproducible comparison report"; panel.nameFieldStringValue = "\(report["id"] as? String ?? "comparison").json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys]).write(to: url, options: .atomic) }
        catch { alert = error.localizedDescription }
    }
    func revealData() { NSWorkspace.shared.open(AppPaths.home) }
}
