import Foundation

public struct DocumentLines: Sendable {
    private let starts: [Int]
    public var count: Int { starts.count }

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
    }

    public func offset(forLine line: Int) -> Int? {
        guard line > 0, line <= count else { return nil }
        return starts[line - 1]
    }

    public func line(atUTF16Offset offset: Int) -> Int {
        var low = 1, high = count
        while low < high {
            let middle = low + (high - low) / 2
            if starts[middle] <= offset { low = middle + 1 }
            else { high = middle }
        }
        return low
    }
}

public struct DocumentMetrics: Sendable {
    private let lines: DocumentLines
    public var lineCount: Int { lines.count }
    public let wordCount: Int
    public let characterCount: Int

    public init(_ text: String) {
        lines = DocumentLines(text)
        var words = 0
        text.enumerateSubstrings(in: text.startIndex..<text.endIndex, options: [.byWords, .substringNotRequired]) {
            _, _, _, _ in words += 1
        }
        wordCount = words
        characterCount = text.count
    }

    /// UTF-16 offset for use with UIKit selections. Lines are one-based.
    public func offset(forLine line: Int) -> Int? {
        lines.offset(forLine: line)
    }
}
