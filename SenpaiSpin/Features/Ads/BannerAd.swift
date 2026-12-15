import GoogleMobileAds
import SwiftUI

extension View {
    /// シートの下にバナー広告を置く（SPEC §10.2）。Pro・撮影モードでは何も置かない。
    func bannerAdInset() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) { BannerAdSlot() }
    }
}

/// バナー広告の置き場所。幅に合わせたアンカー型のアダプティブ バナー（large）の高さを取り、その中に広告を読み込む。
struct BannerAdSlot: View {
    @Environment(ProStore.self) private var pro
    @State private var width: CGFloat = 0

    var body: some View {
        if let unitID = AdPolicy.bannerUnitID,
           AdPolicy.showsBanner(isPro: pro.isPro, screenshotMode: ScreenshotDemo.isEnabled, unitID: unitID) {
            let adSize = largeAnchoredAdaptiveBanner(width: max(width, 320))
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: adSize.size.height)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
                .overlay {
                    if width > 0 {
                        BannerAdView(adSize: adSize, unitID: unitID)
                            .frame(width: adSize.size.width, height: adSize.size.height)
                            .id(Int(width))
                    }
                }
                .background(Theme.paper)
                .accessibilityIdentifier("banner_ad")
        }
    }
}

/// Google Mobile Ads SDK のバナー。作ったときに 1 回だけ読み込む（幅が変わったら作り直す）。
private struct BannerAdView: UIViewRepresentable {
    let adSize: AdSize
    let unitID: String

    func makeUIView(context: Context) -> BannerView {
        AdsSetup.startIfNeeded()
        let banner = BannerView(adSize: adSize)
        banner.adUnitID = unitID
        banner.load(AdsSetup.request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {}
}

/// SDK の初期化と、リクエストの作り方。初期化はバナーを初めて出すときに 1 回だけ行う（Pro・撮影モード・テストでは始めない）。
enum AdsSetup {
    private static var started = false

    static func startIfNeeded() {
        guard !started else { return }
        started = true
        // 広告の内容は全年齢向け（G）に絞る
        MobileAds.shared.requestConfiguration.maxAdContentRating = GADMaxAdContentRating.general
        MobileAds.shared.start()
    }

    /// 個人に合わせない広告のリクエスト。
    static func request() -> Request {
        let request = Request()
        let extras = Extras()
        extras.additionalParameters = AdPolicy.nonPersonalizedParameters
        request.register(extras)
        return request
    }
}
