import Foundation

public struct DocumentMetrics: Sendable {
    public let lineCount: Int
    public let wordCount: Int
    public let characterCount: Int
    private let starts: [Int]

    public init(_ text: String) {
        var lineStarts = [0]
        var previousWasCR = false
        for (index, unit) in text.utf16.enumerated() {
            switch unit {
            case 10 where previousWasCR: lineStarts[lineStarts.count - 1] = index + 1
            case 10, 13, 0x85, 0x2028, 0x2029: lineStarts.append(index + 1)
            default: break
            }
            previousWasCR = unit == 13
        }
        starts = lineStarts
        lineCount = lineStarts.count
        var words = 0
        text.enumerateSubstrings(in: text.startIndex..<text.endIndex, options: [.byWords, .substringNotRequired]) {
            _, _, _, _ in words += 1
        }
        wordCount = words
        characterCount = text.count
    }

    /// UTF-16 offset for use with UIKit selections. Lines are one-based.
    public func offset(forLine line: Int) -> Int? {
        guard line > 0, line <= starts.count else { return nil }
        return starts[line - 1]
    }
}
