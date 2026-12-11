public struct MarkdownHeading: Identifiable, Equatable, Sendable {
    public let line: Int
    public let level: Int
    public let title: String
    public var id: Int { line }
}

public enum MarkdownOutline {
    public static func headings(in source: String) -> [MarkdownHeading] {
        var results: [MarkdownHeading] = []
        var fence: (marker: Character, count: Int)?
        let lines = source.split(omittingEmptySubsequences: false) {
            switch $0 {
            case "\r", "\n", "\r\n", "\u{0085}", "\u{2028}", "\u{2029}": true
            default: false
            }
        }
        for (index, line) in lines.enumerated() {
            let indent = line.prefix { $0 == " " }.count
            guard indent < 4 else { continue }
            let body = line.dropFirst(indent)
            guard let first = body.first else { continue }

            if let open = fence {
                if first == open.marker {
                    let run = body.prefix { $0 == first }.count
                    if run >= open.count && body.dropFirst(run).allSatisfy(isSpace) { fence = nil }
                }
                continue
            }

            if first == "`" || first == "~" {
                let run = body.prefix { $0 == first }.count
                if run >= 3 && (first == "~" || !body.dropFirst(run).contains("`")) {
                    fence = (first, run)
                    continue
                }
            }

            guard first == "#" else { continue }
            let level = body.prefix { $0 == "#" }.count
            guard (1...6).contains(level), let separator = body.dropFirst(level).first,
                  isSpace(separator) else { continue }
            var title = trim(body.dropFirst(level))
            let closing = title.reversed().prefix { $0 == "#" }.count
            if closing > 0 {
                let prefix = title.dropLast(closing)
                if prefix.isEmpty || prefix.last.map(isSpace) == true { title = trim(prefix) }
            }
            if !title.isEmpty {
                results.append(.init(line: index + 1, level: level, title: String(title)))
            }
        }
        return results
    }

    private static func isSpace(_ character: Character) -> Bool {
        character == " " || character == "\t"
    }

    private static func trim(_ text: Substring) -> Substring {
        let start = text.drop(while: isSpace)
        return start.dropLast(start.reversed().prefix(while: isSpace).count)
    }
}
