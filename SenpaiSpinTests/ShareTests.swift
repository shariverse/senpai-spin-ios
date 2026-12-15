import Foundation
@testable import SenpaiSpin
import Testing
import UIKit

@MainActor
struct ShareTests {
    private func makeRoster(task: String = "幹事") -> Roster {
        Roster(template: .senpaiKohai, tierNames: ["先輩", "同期", "後輩"], task: task)
    }

    @Test("共有の本文は1行目・ルールの1文・空行・ハッシュタグ") func shareTextShape() {
        let roster = makeRoster()
        let text = L10n.shareText(task: roster.task, label: "田中", rule: roster.ruleKind)
        let lines = text.components(separatedBy: "\n")
        #expect(lines.count == 4)
        #expect(lines[0].contains("田中"))
        #expect(lines[0].contains("幹事"))
        #expect(lines[1] == L10n.ruleSentence(roster.ruleKind))
        #expect(lines[2].isEmpty)
        #expect(lines[3] == L10n.shareHashtag)
    }

    @Test("お題が空なら1行目に名前だけ") func shareTextWithoutTask() {
        let roster = makeRoster(task: "")
        let first = L10n.shareText(task: "", label: "田中", rule: roster.ruleKind).components(separatedBy: "\n")[0]
        #expect(first.contains("田中"))
        #expect(!first.contains("幹事"))
    }

    @Test("画像があれば画像と本文の2つ、無ければ本文だけ") func shareItems() {
        let both = ShareItem.items(image: 1, text: "本文")
        #expect(both.count == 2)
        if case let .image(value) = both[0] { #expect(value == 1) } else { Issue.record("先頭が画像でない") }
        if case let .text(value) = both[1] { #expect(value == "本文") } else { Issue.record("2 つ目が本文でない") }
        #expect(ShareItem<Int>.items(image: nil, text: "本文").count == 1)
    }

    @Test("共有画像は1080×1350でライトの地") func rendersImage() throws {
        let roster = makeRoster()
        let outcome = SpinOutcome(index: 1, entry: roster.entries[1])
        let image = try #require(ShareImageRenderer.render(roster: roster, outcome: outcome, rotation: 300))
        #expect(image.size == ShareCardView.size)
        #expect(image.scale == 1)
        let corner = try #require(pixel(of: image, x: 4, y: 4))
        // 地はライトの paper（#FBF7F0）。外観のモードによらない
        #expect(zip(corner, [0xFB, 0xF7, 0xF0]).allSatisfy { abs($0 - $1) <= 2 })
    }

    /// 画像の (x, y) の画素の [赤, 緑, 青]（0...255）。
    private func pixel(of image: UIImage, x: Int, y: Int) -> [Int]? {
        guard let cgImage = image.cgImage else { return nil }
        var data = [UInt8](repeating: 0, count: 4)
        guard let context = CGContext(
            data: &data,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.draw(cgImage, in: CGRect(x: -x, y: -(cgImage.height - 1 - y), width: cgImage.width, height: cgImage.height))
        return data.prefix(3).map(Int.init)
    }
}

/// 審査のための約束（SPEC §11）: 文言に賭け・負け・罰などの語を使わない。両方の言語のすべての文言で確かめる。
struct ForbiddenWordsTests {
    private static let forbidden = ["賭け", "負け", "罰", "ギャンブル", "bet", "odds", "casino", "jackpot", "gamble", "lose", "loser", "punish"]

    @Test("文言に賭けや負けの語を使わない", arguments: ["en", "ja"])
    func noForbiddenWords(language: String) throws {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        for key in L10n.keys {
            let value = bundle.localizedString(forKey: key, value: nil, table: nil).lowercased()
            for word in Self.forbidden {
                let pattern = word.allSatisfy(\.isASCII) ? "\\b\(word)\\b" : word
                #expect(value.range(of: pattern, options: .regularExpression) == nil, "\(language) の \(key) に「\(word)」")
            }
        }
    }
}
