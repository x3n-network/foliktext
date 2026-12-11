import Testing
@testable import FolikTextCore

@Test func outlineKeepsMarkdownLevelsAndSourceLines() {
    let text = "# Overview\r\n\r\n   ## Café 🌱 ##\r\n### Literal#\r\n####### Not a heading\r\n    # Code\r\n#No space\r\n## Overview"
    let headings = MarkdownOutline.headings(in: text)
    #expect(headings.map(\.title) == ["Overview", "Café 🌱", "Literal#", "Overview"])
    #expect(headings.map(\.level) == [1, 2, 3, 2])
    #expect(headings.map(\.line) == [1, 3, 4, 8])
}

@Test func outlineIgnoresHeadingsInsideFences() {
    let text = "# Before\n````swift\n# Hidden\n```\n~~~\n# Still hidden\n````  \n~~ c\n   ~~~text\n# Hidden too\n   ~~~~ \n## After\n```\n# Never closed"
    let headings = MarkdownOutline.headings(in: text)
    #expect(headings.map(\.title) == ["Before", "After"])
    #expect(headings.map(\.line) == [1, 12])
}

@Test func outlineSkipsEmptyHeadingsAndIndentedCode() {
    let text = "#\n## ###\n\t## Code\n###\tTab separator\n# [Link](https://example.com)"
    #expect(MarkdownOutline.headings(in: text).map(\.title) == ["Tab separator", "[Link](https://example.com)"])
}
