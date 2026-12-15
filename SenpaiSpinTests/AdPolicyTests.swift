import Foundation
@testable import SenpaiSpin
import Testing

struct AdPolicyTests {
    @Test("バナーは Pro・撮影モード・広告ユニット ID が無いときは出さない") func showsBanner() {
        let unit = "ca-app-pub-3940256099942544/2435281174"
        #expect(AdPolicy.showsBanner(isPro: false, screenshotMode: false, unitID: unit))
        #expect(!AdPolicy.showsBanner(isPro: true, screenshotMode: false, unitID: unit))
        #expect(!AdPolicy.showsBanner(isPro: false, screenshotMode: true, unitID: unit))
        #expect(!AdPolicy.showsBanner(isPro: false, screenshotMode: false, unitID: nil))
        #expect(!AdPolicy.showsBanner(isPro: false, screenshotMode: false, unitID: ""))
        // xcconfig の変数が展開されなかったときも出さない
        #expect(!AdPolicy.showsBanner(isPro: false, screenshotMode: false, unitID: "$(GAD_BANNER_UNIT_ID)"))
    }

    @Test("個人に合わせない広告だけを求める") func nonPersonalized() {
        #expect(AdPolicy.nonPersonalizedParameters == ["npa": "1"])
    }

    @Test("Info.plist に AdMob のアプリ ID・広告ユニット ID・Google の SKAdNetwork の ID がある") func infoPlist() throws {
        let appID = try #require(Bundle.main.object(forInfoDictionaryKey: "GADApplicationIdentifier") as? String)
        #expect(appID.hasPrefix("ca-app-pub-") && appID.contains("~"))
        let unitID = try #require(AdPolicy.bannerUnitID)
        #expect(unitID.hasPrefix("ca-app-pub-") && unitID.contains("/"))
        let items = try #require(Bundle.main.object(forInfoDictionaryKey: "SKAdNetworkItems") as? [[String: String]])
        #expect(items.contains { $0["SKAdNetworkIdentifier"] == "cstr6suwn9.skadnetwork" })
    }

    @Test("トラッキングの許可（ATT）は求めない") func noTrackingPrompt() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "NSUserTrackingUsageDescription") == nil)
    }
}
