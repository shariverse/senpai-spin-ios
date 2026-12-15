@testable import SenpaiSpin
import Testing

@MainActor
struct SettingsTests {
    @Test("バージョンは「x.y.z (ビルド番号)」の形") func versionText() {
        let text = SettingsSheet.versionText
        #expect(text.contains(" ("))
        #expect(text.hasSuffix(")"))
        #expect(!text.contains("?"))
    }

    @Test("同梱の書体のライセンス文を読める") func readsFontLicense() {
        let text = LicensesView.fontLicense
        #expect(text.contains("SIL OPEN FONT LICENSE Version 1.1"))
        #expect(text.contains("Zen Maru Gothic"))
    }

    @Test("外観の選択肢はどれも名前がある", arguments: AppearanceMode.allCases)
    func appearanceNames(mode: AppearanceMode) {
        #expect(!L10n.appearanceName(mode).isEmpty)
    }

    @Test("効果音と触覚の保存の鍵はリリース後に変えない") func keysAreStable() {
        #expect(Config.soundEnabledKey == "soundEnabled")
        #expect(Config.hapticsEnabledKey == "hapticsEnabled")
        #expect(Config.currentRosterKey == "currentRoster")
    }
}
