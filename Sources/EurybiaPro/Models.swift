import Foundation
import AppKit

struct Annotation: Codable, Identifiable, Equatable {
    var id = UUID().uuidString
    var label: String
    var x: Double
    var y: Double
    var width: Double
    var height: Double
    var confidence: Double?
    var origin: String = "manual"
}

struct ResearchImage: Codable, Identifiable {
    var id = UUID().uuidString
    var name: String
    var filePath: String
    var split = "train"
    var reviewed = false
    var annotations: [Annotation] = []
}

struct ResearchProject: Codable {
    var schemaVersion = 1
    var name: String
    var labels = ["Fish", "Shark", "Ray", "Jellyfish", "Coral", "Other organism"]
    var images: [ResearchImage] = []
}

struct ModelRecord: Codable, Identifiable {
    var id: String
    var name: String
    var family: String
    var domain: String
    var license: String
    var source: String?
    var description: String?
    var bytes: Int?
    var path: String?
    var sha256: String?
    var revision: String?
    var trainingClasses: [String]?
    var sizeText: String { bytes.map { ByteCountFormatter.string(fromByteCount: Int64($0), countStyle: .file) } ?? "Local checkpoint" }
}

enum WorkspaceTab: String, CaseIterable, Identifiable {
    case overview = "Overview", annotate = "Annotate", library = "Model Library", train = "Fine-tune", compare = "Compare", settings = "Settings"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .overview: return "square.grid.2x2"
        case .annotate: return "viewfinder"
        case .library: return "square.stack.3d.up"
        case .train: return "slider.horizontal.3"
        case .compare: return "chart.bar.xaxis"
        case .settings: return "gearshape"
        }
    }
}

struct AppFailure: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

enum AppPaths {
    static let home = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("EurybiaPro", isDirectory: true)
    static var resources: URL {
        if let value = ProcessInfo.processInfo.environment["EURYBIA_ROOT"] { return URL(fileURLWithPath: value) }
        if let url = Bundle.main.resourceURL, FileManager.default.fileExists(atPath: url.appendingPathComponent("backend/worker.py").path) { return url }
        return URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    }
    static var defaultPython: String {
        let paths = [home.appendingPathComponent("ml/bin/python3").path, "/opt/homebrew/bin/python3.12", "/opt/homebrew/bin/python3", "/usr/local/bin/python3", "/usr/bin/python3"]
        return paths.first { FileManager.default.isExecutableFile(atPath: $0) } ?? "/usr/bin/python3"
    }
}
