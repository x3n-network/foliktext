import Foundation

/// Foundation supplies block identities and inline formatting without loading web content.
public struct PreviewBlock: Sendable {
    public var text: AttributedString
    public var heading = 0
    public var marker: String?
    public var depth = 0
    public var quoted = false
    public var code = false
    public var rows: [[AttributedString]] = []

    public static func parse(_ source: String) throws -> [Self] {
        let document = try AttributedString(markdown: source)
        var blocks: [Self] = []
        var lastTable: Int?
        var lastRow: Int?
        var seenItems = Set<Int>()
        for (intent, range) in document.runs[\.presentationIntent] {
            try Task.checkCancellation()
            var content = AttributedString(document[range])
            content.presentationIntent = nil
            var block = Self(text: content)
            var ordinal: Int?
            var row: Int?
            var column = 0
            var table: Int?
            for part in intent?.components ?? [] {
                switch part.kind {
                case .header(let level): block.heading = level
                case .codeBlock: block.code = true
                case .blockQuote: block.quoted = true
                case .listItem(let number):
                    block.depth += 1
                    if block.depth == 1, seenItems.insert(part.identity).inserted { ordinal = number }
                case .orderedList: if let ordinal, block.depth == 1 { block.marker = "\(ordinal)." }
                case .unorderedList: if ordinal != nil, block.depth == 1 { block.marker = "•" }
                case .table: table = part.identity
                case .tableHeaderRow, .tableRow: row = part.identity
                case .tableCell(let index): column = index
                default: break
                }
            }
            if let table, let row {
                if table != lastTable {
                    blocks.append(Self(text: ""))
                    lastTable = table
                    lastRow = nil
                }
                let index = blocks.count - 1
                if row != lastRow { blocks[index].rows.append([]); lastRow = row }
                let line = blocks[index].rows.count - 1
                while blocks[index].rows[line].count < column { blocks[index].rows[line].append("") }
                blocks[index].rows[line].append(content)
                continue
            }
            if block.marker != nil, !block.code {
                let prefix = String(content.characters.prefix(4)).lowercased()
                if prefix == "[x] " || prefix == "[ ] " {
                    block.marker = prefix == "[x] " ? "☑" : "☐"
                    block.text = AttributedString(content[content.characters.dropFirst(4).startIndex...])
                }
            }
            blocks.append(block)
        }
        return blocks
    }
}
