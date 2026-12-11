import Foundation
import Testing
@testable import FolikTextCore

@Test func recoverySurvivesFreshStoreAndKeepsExactUnicode() throws {
    let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let store = DraftStore(directory: root)
    let id = UUID()
    try store.record(.init(id: id, name: "Field Notes.md", text: "old", bytes: Data("old".utf8)))
    let text = "e\u{301} 👩🏽‍💻\n"
    let bytes = Data("\u{FEFF}e\u{301} 👩🏽‍💻\r\n".utf8)
    try store.record(.init(id: id, name: "Field Notes.md", text: text, bytes: bytes))
    let fresh = DraftStore(directory: root)
    let item = try #require(fresh.recover().first)
    #expect(try fresh.recover().count == 1)
    #expect(item.id == id)
    #expect(item.text.utf8.elementsEqual(text.utf8))
    #expect(item.bytes == bytes)
    try fresh.remove(id)
    #expect(try store.recover().isEmpty)
}

@Test(arguments: ["ANSI \u{1B}[31mRed\u{1B}[0m\n", "{\\rtf written as an example\n", "\u{0}AB\u{7F}\u{85}\n"])
func recoveryRetainsTextThatExternalImportRejects(_ text: String) throws {
    let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let original = try TextFile(Data([0xFF, 0xFE]) + #require("Original\r\n".data(using: .utf16LittleEndian)))
    let bytes = original.encoded(text)
    let store = DraftStore(directory: root)
    try store.record(.init(id: UUID(), name: "Notes.txt", text: text, bytes: bytes))
    let record = try #require(store.recover().first)
    #expect(throws: TextFile.Failure.self) { try TextFile(record.bytes) }
    let recovered = try TextFile(recovering: record)
    #expect(recovered.text.utf8.elementsEqual(text.utf8))
    #expect(recovered.encoded(text) == bytes)
    #expect(recovered.encoded(text + "More\n") == original.encoded(text + "More\n"))
}

@Test func recoveryDeletionDoesNotAffectOtherDrafts() throws {
    let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: root) }
    let store = DraftStore(directory: root)
    let a = UUID(), b = UUID()
    for id in [a,b] { try store.record(.init(id: id, name: "Same name.txt", text: "draft", bytes: Data("draft".utf8))) }
    try store.remove(a)
    try store.remove(a)
    #expect(try store.recover().map(\.id) == [b])
}
