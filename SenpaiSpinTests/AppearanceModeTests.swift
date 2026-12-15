@testable import SenpaiSpin
import SwiftUI
import Testing

struct AppearanceModeTests {
    @Test("未設定と読めない値は自動として読む") func unknownValuesFallBackToSystem() {
        #expect(AppearanceMode(storedValue: nil) == .system)
        #expect(AppearanceMode(storedValue: "") == .system)
        #expect(AppearanceMode(storedValue: "sepia") == .system)
        #expect(AppearanceMode.default == .system)
    }

    @Test("保存した値をそのまま読む", arguments: AppearanceMode.allCases)
    func readsStoredValue(mode: AppearanceMode) {
        #expect(AppearanceMode(storedValue: mode.rawValue) == mode)
    }

    @Test("保存値はリリース後に変えない") func rawValuesAreStable() {
        #expect(AppearanceMode.allCases.map(\.rawValue) == ["system", "light", "dark"])
        #expect(Config.appearanceModeKey == "appearanceMode")
    }

    @Test("自動は外観を上書きしない") func systemDoesNotOverride() {
        #expect(AppearanceMode.system.colorScheme == nil)
        #expect(AppearanceMode.light.colorScheme == .light)
        #expect(AppearanceMode.dark.colorScheme == .dark)
    }
}
