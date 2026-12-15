import Foundation
@testable import SenpaiSpin
import Testing

/// 文言の鍵ごとに、英語と日本語の両方の値がビルドしたバンドルにあることを確かめる。
struct L10nTests {
    private static func bundle(_ language: String) throws -> Bundle {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        return try #require(Bundle(path: path))
    }

    @Test("すべての鍵に英語と日本語の値がある", arguments: ["en", "ja"])
    func everyKeyIsTranslated(language: String) throws {
        let bundle = try Self.bundle(language)
        for key in L10n.keys {
            let value = bundle.localizedString(forKey: key, value: "__missing__", table: nil)
            #expect(value != "__missing__", "\(language) に \(key) が無い")
            #expect(value != key, "\(language) の \(key) が鍵のまま")
        }
    }

    @Test("最初の立場の名前は日本語で先輩・同期・後輩") func starterTierNamesInJapanese() throws {
        let bundle = try Self.bundle("ja")
        let names = ["tierSenpai", "tierPeer", "tierKohai"].map { bundle.localizedString(forKey: $0, value: nil, table: nil) }
        #expect(names == ["先輩", "同期", "後輩"])
    }
}
