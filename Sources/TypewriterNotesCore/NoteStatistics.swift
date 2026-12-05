import CryptoKit
import Foundation

public struct CursorPosition: Equatable, Sendable {
    public let line: Int
    public let column: Int

    public init(line: Int, column: Int) {
        self.line = line
        self.column = column
    }
}

public enum NoteStatistics {
    public static func cursorPosition(in text: String, utf16Offset: Int) -> CursorPosition {
        let nsText = text as NSString
        let clampedOffset = max(0, min(utf16Offset, nsText.length))
        let prefix = nsText.substring(to: clampedOffset)
        var line = 1
        var lastLineStart = prefix.startIndex
        for idx in prefix.indices where prefix[idx] == "\n" {
            line += 1
            lastLineStart = prefix.index(after: idx)
        }
        let currentLineSlice = prefix[lastLineStart...]
        var column = 1
        for ch in currentLineSlice {
            if ch == "\t" {
                column += 4
            } else {
                column += 1
            }
        }
        return CursorPosition(line: line, column: column)
    }

    public static func wordCount(in text: String) -> Int {
        var count = 0
        text.enumerateSubstrings(in: text.startIndex..<text.endIndex, options: [.byWords, .substringNotRequired]) { _, _, _, _ in
            count += 1
        }
        return count
    }

    public static func characterCount(in text: String, includeSpaces: Bool = true) -> Int {
        if includeSpaces {
            return text.count
        }
        return text.filter { !$0.isWhitespace }.count
    }

    public static func lineCount(in text: String) -> Int {
        if text.isEmpty { return 1 }
        return text.components(separatedBy: "\n").count
    }

    public static func estimatedReadingMinutes(wordCount: Int) -> Int {
        max(1, Int(ceil(Double(wordCount) / 200.0)))
    }

    public static func extractTags(from text: String) -> [String] {
        // Match #word tags (letters/digits/underscore/hyphen), avoiding markdown headings (# Title)
        let pattern = #"(?:^|\s)#([A-Za-z][A-Za-z0-9_-]{1,30})"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let nsText = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        var seen = Set<String>()
        var result: [String] = []
        for match in matches {
            if match.numberOfRanges >= 2 {
                let raw = nsText.substring(with: match.range(at: 1))
                let normalized = raw.lowercased()
                if !seen.contains(normalized) {
                    seen.insert(normalized)
                    result.append(raw)
                }
            }
        }
        return result
    }

    public static func hashPasscode(_ passcode: String) -> String {
        let digest = SHA256.hash(data: Data(passcode.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
