import Foundation
import Testing
@testable import FolikTextCore

@Test(arguments: [
    (String.Encoding.utf16LittleEndian, [UInt8(0xff), 0xfe]),
    (.utf16BigEndian, [0xfe, 0xff]),
    (.utf32LittleEndian, [0xff, 0xfe, 0, 0]),
    (.utf32BigEndian, [0, 0, 0xfe, 0xff])
])
func unicodeBOMRoundTrip(_ encoding: String.Encoding, _ bom: [UInt8]) throws {
    let original = "雪 👩🏽‍💻\r\n"
    let bytes = try Data(bom) + #require(original.data(using: encoding))
    let file = try TextFile(bytes)
    #expect(file.text == "雪 👩🏽‍💻\n")
    #expect(file.encoded(file.text) == bytes)
    #expect(file.encoded(file.text + "next\n") == (try Data(bom) + #require((original + "next\r\n").data(using: encoding))))
}

@Test(arguments: ["{\\rtf1\\ansi Rich text}", "%PDF-1.7\nContent", "abc\u{0000}def", "title\u{001B}[31m", "prefix\u{007F}"])
func rejectsNonPlainText(_ source: String) {
    #expect(throws: (any Error).self) { try TextFile(Data(source.utf8)) }
}

@Test(arguments: ["log", "json", "yaml", "swift", "srt", "", "custom"])
func textSourceSavesAtOriginalPath(_ ext: String) throws {
    let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let url = root.appending(path: ext.isEmpty ? "README" : "Source.\(ext)")
    try Data("same\n".utf8).write(to: url)
    let file = try TextFile.open(url)
    _ = try file.save("edited 🌱\n", at: url)
    #expect(try Data(contentsOf: url) == Data("edited 🌱\n".utf8))
}

@Test(arguments: ["docx", "doc", "rtf", "pages", "pdf", "zip", "png", "xlsx"])
func misleadingContainerExtensionIsNotEditable(_ ext: String) throws {
    let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let url = root.appending(path: "Example.\(ext)")
    let bytes = Data("Not a plain-text document type\n".utf8)
    try bytes.write(to: url)
    #expect(throws: (any Error).self) { try TextFile.open(url) }
    #expect(try Data(contentsOf: url) == bytes)
}

@Test func malformedUnicodeIsNotReplacedSilently() {
    for bytes: [UInt8] in [[0xff, 0xfe, 0x00], [0xfe, 0xff, 0xd8, 0x00], [0, 0, 0xfe, 0xff, 0, 0x11, 0, 0]] {
        #expect(throws: (any Error).self) { try TextFile(Data(bytes)) }
    }
}
