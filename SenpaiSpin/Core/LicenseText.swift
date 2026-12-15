import Foundation

/// ライセンスの全文を画面の幅で読みやすく出すための整形。原文は約 70 文字ごとに改行してあるので、そのまま出すと
/// 画面の幅の折り返しと重なってガタガタになる。段落の中の改行だけを空白でつなぎ、語句は変えない。
/// 空行（段落の区切り）・区切りの線（`-` だけの行）の前後・見出し（英字が大文字だけの行。PREAMBLE など）の後ろの改行は残す。
enum LicenseText {
    static func reflow(_ text: String) -> String {
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n")
        let paragraphs = normalized.components(separatedBy: "\n\n")
        return paragraphs.map(reflowParagraph).joined(separator: "\n\n")
    }

    private static func reflowParagraph(_ paragraph: String) -> String {
        let lines = paragraph.components(separatedBy: "\n")
        var result = ""
        for (index, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard index > 0 else {
                result = trimmed
                continue
            }
            let previous = lines[index - 1].trimmingCharacters(in: .whitespaces)
            let keepsBreak = isRule(trimmed) || isRule(previous) || isHeading(previous) || trimmed.isEmpty || previous.isEmpty
            result += (keepsBreak ? "\n" : " ") + trimmed
        }
        return result
    }

    /// 見出し（英字を含み、小文字が無い行）か。
    private static func isHeading(_ line: String) -> Bool {
        line.contains(where: \.isLetter) && !line.contains(where: \.isLowercase)
    }

    /// 区切りの線（`-` だけの行）か。
    private static func isRule(_ line: String) -> Bool {
        !line.isEmpty && line.allSatisfy { $0 == "-" }
    }
}
