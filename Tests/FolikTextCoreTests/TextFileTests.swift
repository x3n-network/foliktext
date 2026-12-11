import Foundation
import Testing
@testable import FolikTextCore

@Test(arguments: ["hello 👩🏽‍💻\nnext\n", "\u{FEFF}one\r\ntwo\r\n", "one\r\ntwo\nthree\r", ""])
func preservesUnchangedBytes(_ source: String) throws {
    let bytes = Data(source.utf8)
    let file = try TextFile(bytes)
    #expect(file.encoded(file.text) == bytes)
}

@Test func preservesCRLFAndBOMWhenEdited() throws {
    let file = try TextFile(Data("\u{FEFF}hello\r\nworld\r\n".utf8))
    #expect(file.text == "hello\nworld\n")
    #expect(file.encoded(file.text + "🌱\n") == Data("\u{FEFF}hello\r\nworld\r\n🌱\r\n".utf8))
}

@Test func rejectsInvalidUTF8() {
    #expect(throws: TextFile.Failure.unsupportedEncoding) { try TextFile(Data([0xFF])) }
}

@Test func editedFileReopensAtOriginalURL() throws {
    try withFixture { url in
        let file = try TextFile.open(url)
        let draft = file.text + "追加 🌱\n"
        let saved = try file.save(draft, at: url)
        #expect(saved.text == draft)
        #expect(try TextFile.open(url).text == draft)
        #expect(try Data(contentsOf: url) == Data("Hello\r\n追加 🌱\r\n".utf8))
    }
}

@Test func externalChangeBlocksSaveWithoutOverwriting() throws {
    try withFixture { url in
        let file = try TextFile.open(url)
        let external = Data("Changed elsewhere\n".utf8)
        try external.write(to: url, options: .atomic)
        #expect(throws: TextFile.Failure.changedExternally) { try file.save("my unsaved draft", at: url) }
        #expect(try Data(contentsOf: url) == external)
    }
}

@Test func missingOriginalIsNotSilentlyRecreated() throws {
    try withFixture { url in
        let file = try TextFile.open(url)
        try FileManager.default.removeItem(at: url)
        #expect(throws: (any Error).self) { try file.save("my unsaved draft", at: url) }
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }
}

private func withFixture(_ work: (URL) throws -> Void) throws {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: dir) }
    let url = dir.appendingPathComponent("Notes.md")
    try Data("Hello\r\n".utf8).write(to: url)
    try work(url)
}
