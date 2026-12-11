import Testing
@testable import FolikTextCore

@Test func metricsCountLogicalLinesAndUserPerceivedCharacters() {
    let metrics = DocumentMetrics("Hi 👩🏽‍💻\nSecond line\n")
    #expect(metrics.lineCount == 3)
    #expect(metrics.wordCount == 3)
    #expect(metrics.characterCount == 17)
    #expect(metrics.offset(forLine: 2) == 11)
    #expect(metrics.offset(forLine: 3) == 23)
}

@Test func metricsHandleBlankAndMixedNewlines() {
    let empty = DocumentMetrics("")
    #expect(empty.lineCount == 1)
    #expect(empty.wordCount == 0)
    #expect(empty.offset(forLine: 1) == 0)
    #expect(empty.offset(forLine: 2) == nil)
    let mixed = DocumentMetrics("a\r\nb\rc\nd\u{2028}e")
    #expect(mixed.lineCount == 5)
    #expect((1...5).map { mixed.offset(forLine: $0) } == [0, 3, 5, 7, 9])
    #expect(mixed.offset(forLine: Int.min) == nil)
    #expect(mixed.offset(forLine: Int.max) == nil)
}
