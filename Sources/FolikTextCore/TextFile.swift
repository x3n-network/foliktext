import Foundation

public struct TextFile: Sendable {
    public enum Failure: LocalizedError, Equatable {
        case unsupportedEncoding, formattedDocument, changedExternally

        public var errorDescription: String? {
            switch self {
            case .unsupportedEncoding: "FolikText couldn’t read this as plain text. Use UTF-8 or UTF-16/UTF-32 with a byte-order mark. The original wasn’t changed."
            case .formattedDocument: "This is a formatted document or another non-text file. Open it in an app that supports its format. The original wasn’t changed."
            case .changedExternally: "The file changed outside FolikText. Your draft is still open and the original wasn’t overwritten."
            }
        }
    }

    public static let empty = try! Self(Data()) // Empty UTF-8 is always valid.
    public let text: String
    private let original: Data
    private let encoding: String.Encoding
    private let bom: Data
    private let newline: String
    // UTF-32 must precede UTF-16: the LE signatures share their first two bytes.
    private static let signatures: [(Data, String.Encoding)] = [
        (Data([0xFF, 0xFE, 0x00, 0x00]), .utf32LittleEndian),
        (Data([0x00, 0x00, 0xFE, 0xFF]), .utf32BigEndian),
        (Data([0xFF, 0xFE]), .utf16LittleEndian),
        (Data([0xFE, 0xFF]), .utf16BigEndian),
        (Data([0xEF, 0xBB, 0xBF]), .utf8)
    ]
    private static let containerExtensions: Set<String> = [
        "pdf", "rtf", "rtfd", "doc", "docx", "docm", "dot", "dotx", "pages", "odt", "ott",
        "xls", "xlsx", "xlsm", "numbers", "ods", "ppt", "pptx", "key", "odp", "epub",
        "zip", "gz", "bz2", "xz", "7z", "rar", "tar",
        "png", "jpg", "jpeg", "gif", "heic", "webp", "tiff", "bmp", "ico", "mp3", "mp4", "mov",
        "exe", "dylib", "app", "dmg", "sqlite", "sqlite3", "db", "wasm", "class"
    ]

    public init(_ bytes: Data) throws {
        try self.init(bytes, signature: Self.signatures.first { bytes.starts(with: $0.0) }, checkExternalContent: true)
    }

    /// Restore an app-written draft without applying external-file sniffing to its edits.
    public init(recovering draft: RecoveredDraft) throws {
        let expected = Self.normalizedLineEndings(draft.text)
        // The stored string disambiguates a UTF-16 LE draft beginning with NUL
        // and a BOM-less UTF-8 draft beginning with a literal U+FEFF.
        let signatures = Self.signatures.filter { draft.bytes.starts(with: $0.0) }
        for signature in signatures + [(Data(), .utf8)] {
            if let restored = try? Self(draft.bytes, signature: signature, checkExternalContent: false),
               restored.text.utf8.elementsEqual(expected.utf8) {
                self = restored
                return
            }
        }
        throw CocoaError(.fileReadCorruptFile)
    }

    private init(_ bytes: Data, signature: (Data, String.Encoding)?, checkExternalContent: Bool) throws {
        original = bytes
        let (signature, format) = signature ?? (Data(), .utf8)
        encoding = format
        bom = signature
        let body = bytes.dropFirst(signature.count)
        let decoded = body.isEmpty ? "" : String(data: body, encoding: format)
        // Some decoders accept incomplete code units. Require exact byte round-trip before editing.
        guard let source = decoded, source.data(using: format) == body else { throw Failure.unsupportedEncoding }
        if checkExternalContent {
            guard !source.unicodeScalars.contains(where: { scalar in
                let code = scalar.value
                return (code < 32 && code != 9 && code != 10 && code != 12 && code != 13)
                    || (127...159).contains(code)
            }) else { throw Failure.unsupportedEncoding }
            let header = source.prefix(1024).drop(while: \.isWhitespace)
            guard !header.hasPrefix("{\\rtf"), !header.hasPrefix("%PDF-"),
                  !header.hasPrefix("SQLite format 3") else { throw Failure.formattedDocument }
        }
        var counts: [Character: Int] = [:]
        var order: [Character] = []
        var normalized = String()
        normalized.reserveCapacity(body.count)
        for character in source {
            if character == "\r\n" || character == "\n" || character == "\r" {
                if counts[character] == nil { order.append(character) }
                counts[character, default: 0] += 1
                normalized.append("\n")
            } else {
                normalized.append(character)
            }
        }
        let dominant = order.reduce("\n" as Character) { best, candidate in
            counts[candidate, default: 0] > counts[best, default: 0] ? candidate : best
        }
        newline = String(dominant)
        text = normalized
    }

    public func encoded(_ draft: String) -> Data {
        guard !draft.utf8.elementsEqual(text.utf8) else { return original }
        let normalized = Self.normalizedLineEndings(draft)
        let body = newline == "\n" ? normalized : normalized.replacingOccurrences(of: "\n", with: newline)
        // All admitted encodings are Unicode and represent every Swift String.
        return bom + body.data(using: encoding)!
    }

    private static func normalizedLineEndings(_ text: String) -> String {
        guard text.utf8.contains(13) else { return text }
        return text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
    }

    public static func open(_ url: URL) throws -> Self {
        try scoped(url) {
            var coordinationError: NSError?
            var result: Result<Self, any Error>?
            NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { actualURL in
                result = Result {
                    let values = try actualURL.resourceValues(forKeys: [.isRegularFileKey])
                    guard values.isRegularFile == true,
                          !Self.containerExtensions.contains(url.pathExtension.lowercased()) else {
                        throw Failure.formattedDocument
                    }
                    return try Self(Data(contentsOf: actualURL))
                }
            }
            return try finish(result, error: coordinationError)
        }
    }

    public func save(_ draft: String, at url: URL) throws -> Self {
        let replacement = encoded(draft)
        let saved = try Self(replacement)
        return try Self.scoped(url) {
            var coordinationError: NSError?
            var result: Result<Self, any Error>?
            NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &coordinationError) { actualURL in
                result = Result {
                    guard try Data(contentsOf: actualURL) == original else { throw Failure.changedExternally }
                    if replacement != original { try replacement.write(to: actualURL, options: .atomic) }
                    return saved
                }
            }
            return try Self.finish(result, error: coordinationError)
        }
    }

    private static func scoped<T>(_ url: URL, _ operation: () throws -> T) rethrows -> T {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        return try operation()
    }

    private static func finish<T>(_ result: Result<T, any Error>?, error: NSError?) throws -> T {
        if let error { throw error }
        guard let result else { throw CocoaError(.fileReadUnknown) }
        return try result.get()
    }
}
