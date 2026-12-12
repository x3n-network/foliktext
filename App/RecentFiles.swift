import Foundation

struct RecentFile: Identifiable, Codable {
    let id: UUID
    let name: String
    let bookmark: Data

    init(url: URL) throws {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        id = UUID()
        name = url.lastPathComponent
        bookmark = try url.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
    }

    func resolve() throws -> URL {
        var stale = false
        return try URL(resolvingBookmarkData: bookmark, options: .withoutUI, relativeTo: nil, bookmarkDataIsStale: &stale)
    }
}

struct RecentFiles {
    let directory: URL
    private var file: URL { directory.appending(path: "Recent.plist") }

    func load() -> [RecentFile] {
        (try? PropertyListDecoder().decode([RecentFile].self, from: Data(contentsOf: file))) ?? []
    }

    func remember(_ url: URL, replacing id: UUID? = nil) throws -> [RecentFile] {
        let item = try RecentFile(url: url)
        let others = load().filter { $0.id != id && (try? $0.resolve().standardizedFileURL) != url.standardizedFileURL }
        let list = [item] + Array(others.prefix(4))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var folder = directory
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        try PropertyListEncoder().encode(list).write(to: file, options: [.atomic, .completeFileProtection])
        return Array(list)
    }

    func clear() throws {
        do { try FileManager.default.removeItem(at: file) }
        catch let error as CocoaError where error.code == .fileNoSuchFile { }
    }
}
