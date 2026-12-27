import Foundation

enum ExportError: LocalizedError {
    case healthDataUnavailable
    case authorizationFailed
    case noFolder
    case folderAccessDenied
    case noHealthData
    case writeFailed(String)

    var errorDescription: String? {
        switch self {
        case .healthDataUnavailable:
            return "Apple Health is not available on this device."
        case .authorizationFailed:
            return "Health access was not granted."
        case .noFolder:
            return "Choose the health-data folder inside your Obsidian vault first."
        case .folderAccessDenied:
            return "Could not access the chosen folder. Choose it again in the app."
        case .noHealthData:
            return "No Apple Health data was found for that day. Check Health permissions."
        case .writeFailed(let message):
            return "Could not write the note: \(message)"
        }
    }
}

enum ExportFolderStore {
    private static let bookmarkKey = "exportFolderBookmark"
    private static let nameKey = "exportFolderName"

    static var folderName: String? {
        UserDefaults.standard.string(forKey: nameKey)
    }

    static func save(_ url: URL) throws {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }

        let bookmark = try url.bookmarkData(
            options: [.minimalBookmark],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        UserDefaults.standard.set(bookmark, forKey: bookmarkKey)
        UserDefaults.standard.set(url.lastPathComponent, forKey: nameKey)
    }

    static func resolve() throws -> URL {
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else {
            throw ExportError.noFolder
        }

        var stale = false
        let url = try URL(
            resolvingBookmarkData: data,
            options: [.withoutUI],
            relativeTo: nil,
            bookmarkDataIsStale: &stale
        )
        guard url.startAccessingSecurityScopedResource() else {
            throw ExportError.folderAccessDenied
        }
        return url
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: bookmarkKey)
        UserDefaults.standard.removeObject(forKey: nameKey)
    }
}
