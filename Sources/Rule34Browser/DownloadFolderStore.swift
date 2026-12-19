import AppKit
import Combine
import Foundation

@MainActor
final class DownloadFolderStore: ObservableObject {
    @Published private(set) var folderURL: URL?

    private let folderPathKey = "downloadFolderPath"
    private let bookmarkKey = "downloadFolderBookmark"

    init() {
        let defaults = UserDefaults.standard
        if let bookmark = defaults.data(forKey: bookmarkKey) {
            var isStale = false
            if let restoredURL = try? URL(
                resolvingBookmarkData: bookmark,
                options: [.withSecurityScope],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            ) {
                let hasScopedAccess = restoredURL.startAccessingSecurityScopedResource()
                let isUsable = Self.isUsableDirectory(restoredURL)
                if hasScopedAccess {
                    restoredURL.stopAccessingSecurityScopedResource()
                }
                if isUsable {
                    folderURL = restoredURL.standardizedFileURL
                    if isStale {
                        try? persistFolder(restoredURL)
                    }
                    return
                }
            }
        }

        if let path = defaults.string(forKey: folderPathKey) {
            let url = URL(fileURLWithPath: path, isDirectory: true)
            if Self.isUsableDirectory(url) {
                folderURL = url.standardizedFileURL
                return
            }
        }

        defaults.removeObject(forKey: bookmarkKey)
    }

    func chooseFolder() throws {
        let panel = NSOpenPanel()
        panel.title = "Choose Download Folder"
        panel.message = "Choose a folder that Rule34 Browser can write to."
        panel.prompt = "Choose Folder"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        if let folderURL, Self.isUsableDirectory(folderURL) {
            panel.directoryURL = folderURL
        } else {
            panel.directoryURL = FileManager.default.urls(
                for: .downloadsDirectory,
                in: .userDomainMask
            ).first
        }

        guard panel.runModal() == .OK, let url = panel.url else { return }
        let selectedURL = url.standardizedFileURL
        let hasScopedAccess = selectedURL.startAccessingSecurityScopedResource()
        defer {
            if hasScopedAccess {
                selectedURL.stopAccessingSecurityScopedResource()
            }
        }
        try Self.validateWritableDirectory(selectedURL)
        try persistFolder(selectedURL)
        folderURL = selectedURL
    }

    func save(_ post: Rule34Post) async throws -> URL {
        guard let folderURL, let fileURL = post.fileURL else {
            throw DownloadError.missingFolderOrFile
        }

        let hasScopedAccess = folderURL.startAccessingSecurityScopedResource()
        defer {
            if hasScopedAccess {
                folderURL.stopAccessingSecurityScopedResource()
            }
        }
        try Self.validateWritableDirectory(folderURL)

        let (temporaryURL, response) = try await URLSession.shared.download(from: fileURL)
        if let response = response as? HTTPURLResponse,
           !(200..<300).contains(response.statusCode) {
            throw DownloadError.serverResponse(response.statusCode)
        }

        let fileExtension = preferredExtension(from: response, sourceURL: fileURL)
        let destination = uniqueDestination(
            in: folderURL,
            fileName: "rule34-\(post.id).\(fileExtension)"
        )
        guard FileManager.default.fileExists(atPath: temporaryURL.path) else {
            throw DownloadError.temporaryDownloadMissing(temporaryURL.path)
        }

        try DownloadFileInstaller.install(
            temporaryURL,
            to: destination,
            in: folderURL
        )
        do {
            try FileManager.default.removeItem(at: temporaryURL)
        } catch {
            NSLog("Rule34 Browser couldn't remove temporary download at %@: %@", temporaryURL.path, error.localizedDescription)
        }
        return destination
    }

    private func persistFolder(_ url: URL) throws {
        let defaults = UserDefaults.standard
        defaults.set(url.path, forKey: folderPathKey)

        do {
            let bookmark = try url.bookmarkData(
                options: [.withSecurityScope],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            defaults.set(bookmark, forKey: bookmarkKey)
        } catch {
            // Unsandboxed builds do not need a security-scoped bookmark.
            defaults.removeObject(forKey: bookmarkKey)
        }
    }

    private static func isUsableDirectory(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
            && isDirectory.boolValue
    }

    private static func validateWritableDirectory(_ url: URL) throws {
        guard isUsableDirectory(url) else {
            throw DownloadError.folderUnavailable(url.path)
        }

        let probeURL = url.appendingPathComponent(".rule34-write-test-\(UUID().uuidString)")
        guard FileManager.default.createFile(atPath: probeURL.path, contents: Data()) else {
            throw DownloadError.folderNotWritable(url.path)
        }
        do {
            try FileManager.default.removeItem(at: probeURL)
        } catch {
            throw DownloadError.folderNotWritable(url.path)
        }
    }

    private func preferredExtension(from response: URLResponse, sourceURL: URL) -> String {
        let sourceExtension = sourceURL.pathExtension.lowercased()
        if !sourceExtension.isEmpty {
            return sourceExtension
        }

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

    private func uniqueDestination(in folder: URL, fileName: String) -> URL {
        let fileManager = FileManager.default
        let initialURL = folder.appendingPathComponent(fileName)
        guard fileManager.fileExists(atPath: initialURL.path) else { return initialURL }

        let name = initialURL.deletingPathExtension().lastPathComponent
        let ext = initialURL.pathExtension
        var suffix = 2
        while true {
            let candidate = folder.appendingPathComponent("\(name)-\(suffix).\(ext)")
            if !fileManager.fileExists(atPath: candidate.path) { return candidate }
            suffix += 1
        }
    }
}

enum DownloadFileInstaller {
    static func install(_ source: URL, to destination: URL, in folder: URL) throws {
        guard FileManager.default.fileExists(atPath: source.path) else {
            throw DownloadError.temporaryDownloadMissing(source.path)
        }

        let stagedFile = folder.appendingPathComponent(".rule34-\(UUID().uuidString).download")
        do {
            try FileManager.default.copyItem(at: source, to: stagedFile)
            try FileManager.default.moveItem(at: stagedFile, to: destination)
        } catch {
            do {
                if FileManager.default.fileExists(atPath: stagedFile.path) {
                    try FileManager.default.removeItem(at: stagedFile)
                }
            } catch {
                NSLog("Rule34 Browser couldn't remove incomplete file at %@: %@", stagedFile.path, error.localizedDescription)
            }
            throw DownloadError.couldNotSave(destination.path, underlying: error)
        }
    }
}

enum DownloadError: LocalizedError {
    case missingFolderOrFile
    case folderUnavailable(String)
    case folderNotWritable(String)
    case temporaryDownloadMissing(String)
    case couldNotSave(String, underlying: Error)
    case serverResponse(Int)

    var errorDescription: String? {
        switch self {
        case .missingFolderOrFile:
            return "Choose a download folder and make sure this post has a downloadable file."
        case .folderUnavailable(let path):
            return "The selected download folder is no longer available: \(path). Choose another folder."
        case .folderNotWritable(let path):
            return "Rule34 Browser can't write to \(path). Choose a different download folder or check its permissions."
        case .temporaryDownloadMissing(let path):
            return "The downloaded file wasn't available at its temporary location: \(path). Please try again."
        case .couldNotSave(let path, let underlying):
            return "Couldn't save the download to \(path): \(underlying.localizedDescription)"
        case .serverResponse(let statusCode):
            return "The media server returned HTTP \(statusCode)."
        }
    }
}
