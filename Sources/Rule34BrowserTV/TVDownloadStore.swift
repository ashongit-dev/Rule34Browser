import Combine
import Foundation

@MainActor
final class TVDownloadStore: ObservableObject {
    @Published private(set) var files: [URL] = []

    private let fileManager = FileManager.default

    init() {
        refresh()
    }

    func refresh() {
        do {
            let folder = try downloadsDirectory()
            files = try fileManager.contentsOfDirectory(
                at: folder,
                includingPropertiesForKeys: [.contentModificationDateKey],
                options: [.skipsHiddenFiles]
            )
            .filter { $0.lastPathComponent.hasPrefix("rule34-") }
            .sorted {
                let firstDate = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                let secondDate = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                return firstDate > secondDate
            }
        } catch {
            NSLog("Rule34 Browser couldn't list Apple TV downloads: %@", error.localizedDescription)
            files = []
        }
    }

    func save(_ post: Rule34Post) async throws -> URL {
        guard let sourceURL = post.fileURL else {
            throw TVDownloadError.missingMedia
        }

        let directory = try downloadsDirectory()
        let (temporaryURL, response) = try await URLSession.shared.download(from: sourceURL)
        if let response = response as? HTTPURLResponse,
           !(200..<300).contains(response.statusCode) {
            throw TVDownloadError.serverResponse(response.statusCode)
        }

        let fileExtension = preferredExtension(from: response, sourceURL: sourceURL)
        let destination = uniqueDestination(
            in: directory,
            fileName: "rule34-\(post.id).\(fileExtension)"
        )

        do {
            try fileManager.moveItem(at: temporaryURL, to: destination)
        } catch {
            throw TVDownloadError.couldNotSave(destination.path, underlying: error)
        }
        refresh()
        return destination
    }

    func remove(_ file: URL) throws {
        guard file.deletingLastPathComponent().standardizedFileURL == (try downloadsDirectory()).standardizedFileURL else {
            throw TVDownloadError.folderUnavailable(file.deletingLastPathComponent().path)
        }
        try fileManager.removeItem(at: file)
        refresh()
    }

    private func downloadsDirectory() throws -> URL {
        guard let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else {
            throw TVDownloadError.folderUnavailable("Apple TV app storage")
        }
        let directory = documents.appendingPathComponent("Downloads", isDirectory: true)
        do {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        } catch {
            throw TVDownloadError.couldNotSave(directory.path, underlying: error)
        }
        return directory
    }

    private func preferredExtension(from response: URLResponse, sourceURL: URL) -> String {
        let sourceExtension = sourceURL.pathExtension.lowercased()
        if !sourceExtension.isEmpty { return sourceExtension }

        switch response.mimeType?.lowercased() {
        case "image/jpeg": return "jpg"
        case "image/png": return "png"
        case "image/gif": return "gif"
        case "image/webp": return "webp"
        case "video/mp4": return "mp4"
        case "video/webm": return "webm"
        default: return "bin"
        }
    }

    private enum TVDownloadError: LocalizedError {
        case missingMedia
        case folderUnavailable(String)
        case couldNotSave(String, underlying: Error)
        case serverResponse(Int)

        var errorDescription: String? {
            switch self {
            case .missingMedia:
                return "This post doesn't have a downloadable file."
            case .folderUnavailable(let path):
                return "Apple TV storage is unavailable: \(path)"
            case .couldNotSave(let path, let underlying):
                return "Couldn't save the media to \(path): \(underlying.localizedDescription)"
            case .serverResponse(let statusCode):
                return "The media server returned HTTP \(statusCode)."
            }
        }
    }

    private func uniqueDestination(in folder: URL, fileName: String) -> URL {
        let initialURL = folder.appendingPathComponent(fileName)
        guard fileManager.fileExists(atPath: initialURL.path) else { return initialURL }

        let name = initialURL.deletingPathExtension().lastPathComponent
        let fileExtension = initialURL.pathExtension
        var suffix = 2
        while true {
            let candidate = folder.appendingPathComponent("\(name)-\(suffix).\(fileExtension)")
            if !fileManager.fileExists(atPath: candidate.path) { return candidate }
            suffix += 1
        }
    }
}
