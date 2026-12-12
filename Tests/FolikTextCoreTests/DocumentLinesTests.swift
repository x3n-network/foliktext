import Testing
@testable import FolikTextCore

@Test func logicalLinesMatchUTF16OffsetsAtWrapIndependentBoundaries() {
    let lines = DocumentLines("🙂abc\r\n\nZ\u{2028}")
    #expect(lines.count == 4)
    #expect((1...4).map { lines.offset(forLine: $0) } == [0, 7, 8, 10])
    #expect((0...10).map { lines.line(atUTF16Offset: $0) } == [1, 1, 1, 1, 1, 1, 1, 2, 3, 3, 4])
    #expect(DocumentLines("").offset(forLine: 1) == 0)
}
