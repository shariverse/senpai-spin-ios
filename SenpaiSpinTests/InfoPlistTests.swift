import Foundation
import Testing

struct InfoPlistTests {
    /// 英語（元の言語）は、Info.plist の値をそのまま使う（`en.lproj/InfoPlist.strings` は作られない）。
    @Test("ホーム画面のアプリ名は、英語で Senpai Spin") func displayNameInEnglish() {
        #expect(Bundle.main.infoDictionary?["CFBundleDisplayName"] as? String == "Senpai Spin")
    }

    @Test("ホーム画面のアプリ名は、日本語で先輩スピン") func displayNameInJapanese() throws {
        let path = try #require(Bundle.main.path(forResource: "InfoPlist", ofType: "strings", inDirectory: nil, forLocalization: "ja"))
        let strings = try #require(NSDictionary(contentsOfFile: path) as? [String: String])
        #expect(strings["CFBundleDisplayName"] == "先輩スピン")
    }
}
