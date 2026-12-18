import Foundation
import Testing

struct InfoPlistTests {
    /// 英語（元の言語）は、Info.plist の値をそのまま使う（`en.lproj/InfoPlist.strings` は作られない）。
    @Test("ホーム画面のアプリ名は、英語で Senpai Spin") func displayNameInEnglish() {
        #expect(Bundle.main.infoDictionary?["CFBundleDisplayName"] as? String == "Senpai Spin")
    }

    @Test("ホーム画面のアプリ名は、日本語で先輩スピン") func displayNameInJapanese() throws {
        #expect(try japaneseStrings()["CFBundleDisplayName"] == "先輩スピン")
    }

    /// 写真への追加の許可の文が無いと、共有シートに「画像を保存」が出ない。読み取りの許可は求めない。
    @Test("写真への追加の許可の文があり、読み取りの許可は求めない") func photoLibraryAddOnly() {
        let info = Bundle.main.infoDictionary
        #expect(info?["NSPhotoLibraryAddUsageDescription"] as? String == "Used to save result images and videos to your photos.")
        #expect(info?["NSPhotoLibraryUsageDescription"] == nil)
    }

    @Test("写真への追加の許可の文は、日本語に訳してある") func photoLibraryAddInJapanese() throws {
        #expect(try japaneseStrings()["NSPhotoLibraryAddUsageDescription"] == "結果の画像と動画を写真に保存するために使います。")
    }

    private func japaneseStrings() throws -> [String: String] {
        let path = try #require(Bundle.main.path(forResource: "InfoPlist", ofType: "strings", inDirectory: nil, forLocalization: "ja"))
        return try #require(NSDictionary(contentsOfFile: path) as? [String: String])
    }
}
