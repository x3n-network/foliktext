import SwiftUI
import UniformTypeIdentifiers

struct CopyDocument: FileDocument {
    static var markdown: UTType { UTType(importedAs: "net.daringfireball.markdown", conformingTo: .plainText) }
    static var readableContentTypes: [UTType] { [.plainText, markdown] }

    let text: String
    let bytes: Data

    init(text: String, bytes: Data) { self.text = text; self.bytes = bytes }
    init(configuration: ReadConfiguration) throws { throw CocoaError(.fileReadUnsupportedScheme) }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: bytes)
    }
}
