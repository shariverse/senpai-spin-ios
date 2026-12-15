import Foundation

/// バナー広告の出し方（SPEC §10.2）。広告は個人に合わせない広告だけで、出すのはシート（立場の編集・グループ・設定）の下だけ。
enum AdPolicy {
    /// Info.plist に書いた、バナーの広告ユニット ID の鍵（値は xcconfig の `GAD_BANNER_UNIT_ID`）。
    static let bannerUnitIDKey = "GADBannerUnitID"

    /// 個人に合わせない広告を求めるときに、リクエストに付ける値（`npa=1`）。
    static let nonPersonalizedParameters = ["npa": "1"]

    /// バナーを出すか。Pro・撮影モード（App Store のスクリーンショットと UI テスト）・広告ユニット ID が無いときは出さない。
    static func showsBanner(isPro: Bool, screenshotMode: Bool, unitID: String?) -> Bool {
        guard let unitID, !unitID.isEmpty, !unitID.hasPrefix("$(") else { return false }
        return !isPro && !screenshotMode
    }

    /// Info.plist に書いたバナーの広告ユニット ID。
    static var bannerUnitID: String? {
        Bundle.main.object(forInfoDictionaryKey: bannerUnitIDKey) as? String
    }
}
