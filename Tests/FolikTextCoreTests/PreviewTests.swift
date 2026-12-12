import Foundation
import Testing
import FolikTextCore

@Test func previewUsesStructuralMarkdown() throws {
    let source = """
    # Trip
    Next **stop**
    - [x] Train
      - ticket

    > Leave early

    ```swift
    # literal **text**
    ```

    Place|Time
    ---|---
    Pier|6:00
    """
    let blocks = try PreviewBlock.parse(source)
    #expect(blocks.count == 7)
    guard blocks.count == 7 else { return }
    #expect(blocks[0].heading == 1)
    #expect(String(blocks[1].text.characters) == "Next stop")
    #expect(blocks[2].marker == "☑")
    #expect(String(blocks[2].text.characters) == "Train")
    #expect(blocks[3].depth == 2)
    #expect(blocks[4].quoted)
    #expect(blocks[5].code && String(blocks[5].text.characters).contains("# literal **text**"))
    #expect(blocks[6].rows.map { $0.map { String($0.characters) } } == [["Place", "Time"], ["Pier", "6:00"]])
}
