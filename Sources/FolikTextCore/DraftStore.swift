import Foundation

public struct RecoveredDraft: Codable, Sendable, Identifiable {
    public let id: UUID
    public let name: String
    public let text: String
    public let bytes: Data
    public let isNew: Bool?
    public init(id: UUID, name: String, text: String, bytes: Data, isNew: Bool? = nil) {
        self.isNew = isNew
        self.id = id
        self.name = name
        self.text = text
        self.bytes = bytes
    }
}

public struct DraftStore: Sendable {
    public let directory: URL
    public init(directory: URL) { self.directory = directory }
    public func record(_ draft: RecoveredDraft) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        #if os(iOS)
        var folder = directory
        var attributes = URLResourceValues()
        attributes.isExcludedFromBackup = true
        try folder.setResourceValues(attributes)
        let options: Data.WritingOptions = [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
        #else
        let options: Data.WritingOptions = .atomic
        #endif
        try JSONEncoder().encode(draft).write(to: location(draft.id), options: options)
    }

    public func recover() throws -> [RecoveredDraft] {
        let files: [URL]
        do {
            files = try FileManager.default.contentsOfDirectory(at: directory,
                includingPropertiesForKeys: [.contentModificationDateKey], options: .skipsHiddenFiles)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return []
        }
        let decoder = JSONDecoder()
        return try files.filter { $0.pathExtension == "json" }.map { url in
            let draft = try decoder.decode(RecoveredDraft.self, from: Data(contentsOf: url))
            guard location(draft.id).lastPathComponent == url.lastPathComponent else {
                throw CocoaError(.fileReadCorruptFile)
            }
            let date = try url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate ?? .distantPast
            return (draft, date)
        }.sorted { $0.1 > $1.1 }.map { $0.0 }
    }

    public func remove(_ id: UUID) throws {
        do { try FileManager.default.removeItem(at: location(id)) }
        catch let error as CocoaError where error.code == .fileNoSuchFile { }
    }

    private func location(_ id: UUID) -> URL {
        directory.appending(path: id.uuidString + ".json")
    }
}
