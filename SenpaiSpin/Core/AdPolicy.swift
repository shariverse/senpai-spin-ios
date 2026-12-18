import Foundation

/// バナー広告の出し方（SPEC §10.2）。広告は個人に合わせない広告だけで、出すのはシート（立場の編集・グループ・設定）の下だけ。
enum AdPolicy {
    /// Info.plist に書いた、バナーの広告ユニット ID の鍵（値は xcconfig の `GAD_BANNER_UNIT_ID`）。
    static let bannerUnitIDKey = "GADBannerUnitID"

    /// 個人に合わせない広告を求めるときに、リクエストに付ける値（`npa=1`）。
    static let nonPersonalizedParameters = ["npa": "1"]

    /// 広告を出す利用者か。Pro・撮影モード（App Store のスクリーンショットと UI テスト）・広告ユニット ID が無いときは出さない。
    /// 広告の同意（UMP）も、この利用者にだけ求める。
    static func servesAds(isPro: Bool, screenshotMode: Bool, unitID: String?) -> Bool {
        guard let unitID, !unitID.isEmpty, !unitID.hasPrefix("$(") else { return false }
        return !isPro && !screenshotMode
    }

    /// バナーを出すか。広告を出す利用者で、広告の同意（UMP）の結果、広告を求めてよいとき（同意が要らない地域を含む）だけ。
    static func showsBanner(isPro: Bool, screenshotMode: Bool, unitID: String?, canRequestAds: Bool) -> Bool {
        servesAds(isPro: isPro, screenshotMode: screenshotMode, unitID: unitID) && canRequestAds
    }

    /// 設定に「広告のプライバシー設定」を出すか。UMP が要ると返した利用者（EEA・英国・スイスなど）だけで、撮影モードでは出さない。
    static func showsPrivacyOptions(required: Bool, screenshotMode: Bool) -> Bool {
        required && !screenshotMode
    }

    /// Info.plist に書いたバナーの広告ユニット ID。
    static var bannerUnitID: String? {
        Bundle.main.object(forInfoDictionaryKey: bannerUnitIDKey) as? String
    }
}
