import Foundation
import Observation
import UserMessagingPlatform

/// 広告の同意（Google の UMP。SPEC §10.2）。EEA・英国・スイスなど、同意が要る地域の利用者にだけ同意の画面を出す。
/// 同意が要らない地域では画面を出さず、`canRequestAds` が真になる。アプリに 1 つだけ作り、environment で配る。
@Observable
final class AdConsent {
    /// 広告を求めてよいか（同意を得た・同意が要らない地域）。前の起動で得た同意も含む。
    private(set) var canRequestAds = ConsentInformation.shared.canRequestAds
    /// 設定に「広告のプライバシー設定」を出す必要があるか（同意が要る地域）。
    private(set) var privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required

    @ObservationIgnored private var gathering = false

    /// 同意の情報を読み直し、要るときだけ同意の画面を出す。起動のたびに呼ぶ（同意の期限切れ・地域の変化を拾う）。
    /// 読めない・出せないときは、前に得た同意のまま（`canRequestAds` が偽なら広告は出さない）。
    func gatherIfNeeded() async {
        guard !gathering else { return }
        gathering = true
        defer { gathering = false }
        do {
            try await ConsentInformation.shared.requestConsentInfoUpdate(with: Self.parameters())
            try await ConsentForm.loadAndPresentIfRequired(from: nil)
        } catch {
            // 通信できない・AdMob にメッセージが無いなど。前の同意のまま続ける
        }
        sync()
    }

    /// 設定の「広告のプライバシー設定」。同意を選び直す画面を出す。
    func presentPrivacyOptions() async {
        try? await ConsentForm.presentPrivacyOptionsForm(from: nil)
        sync()
    }

    private func sync() {
        canRequestAds = ConsentInformation.shared.canRequestAds
        privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }

    /// Debug ビルドで `-ump-debug-eea` を付けて起動すると、EEA にいるものとして同意の画面を確かめられる（Simulator はテスト端末として扱われる）。
    private static func parameters() -> RequestParameters {
        let parameters = RequestParameters()
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-ump-debug-eea") {
            let debug = DebugSettings()
            debug.geography = .EEA
            parameters.debugSettings = debug
        }
        #endif
        return parameters
    }
}
