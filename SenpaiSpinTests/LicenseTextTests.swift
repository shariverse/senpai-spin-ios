@testable import SenpaiSpin
import Testing

struct LicenseTextTests {
    @Test("段落の中の改行は空白でつなぎ空行は残す") func joinsLinesWithinParagraphs() {
        let text = "This Font Software is licensed\nunder the SIL Open Font License.\n\nPREAMBLE\nThe goals"
        #expect(LicenseText.reflow(text) == "This Font Software is licensed under the SIL Open Font License.\n\nPREAMBLE\nThe goals")
    }

    @Test("区切りの線の前後の改行は残す") func keepsRules() {
        let text = "----\nSIL OPEN FONT LICENSE\n----"
        #expect(LicenseText.reflow(text) == text)
    }

    @Test("語句は変えない") func keepsWords() {
        let text = "a  b\nc\r\nd"
        let words = LicenseText.reflow(text).split(whereSeparator: \.isWhitespace)
        #expect(words == ["a", "b", "c", "d"])
    }
}
