import SwiftUI
import UIKit

/// 配色・書体のトークン。View は色や書体を直接書かず、ここから引く。
///
/// 見た目の方向は「明るく軽い、職場や部活の集まりのノリ」。カジノやスロットに見える配色（金・紫の暗い地・電飾）は使わない。
/// 色は `Color(light:dark:)` の 2 値で、外観のモード（`AppearanceMode`）がウィンドウに当てた外観で決まる。
/// 盤面・立場の色・朱色の塗りは外観に依らず固定にする（共有画像・共有動画と画面で同じ見た目にするため）。
/// 追加した配色は `ThemeContrastTests` でコントラスト比を確かめる。
enum Theme {
    // MARK: 地と文字

    /// 画面の地（生成りの紙）。
    static let paper = Color(light: 0xFBF7F0, dark: 0x15171F)
    /// カード・入力欄・シートの面。
    static let card = Color(light: 0xFFFFFF, dark: 0x1F222C)
    /// 区切り線・枠。
    static let line = Color(light: 0xE6DED1, dark: 0x30343F)
    /// 本文。
    static let ink = Color(light: 0x22252E, dark: 0xF3EFE7)
    /// 補助の文字（説明・注記・確率の数字の単位など）。
    static let subInk = Color(light: 0x5F6573, dark: 0xA7ADBA)

    // MARK: 朱色（決まりの印）

    /// スピンのボタンと「決まり」の印の塗り。外観で変えない。
    static let shu = Color(hex: 0xD93A26)
    /// 朱色の塗りの上の文字。
    static let onShu = Color(hex: 0xFFFFFF)
    /// 地の上に置く朱色の文字（リンク・強調）。
    static let shuText = Color(light: 0xC0311E, dark: 0xFF7D66)

    // MARK: 立場の色

    /// 立場の色（上の段から順）。同じ立場の人は同じ色で塗り、スライスの間は `wheelSeparator` の線で分ける。
    /// 盤面の上で「どの立場がどれだけの広さか」が色のかたまりで見える。段は最大 `Config.maxTiers`（6）で、色も 6 つ。
    /// 色は立場の見分けだけに使い、重みの大小（上ほど・下ほど）は表さない。
    /// 標準のテーマの色。ほかのテーマは `tierColor(rank:theme:)` で引く（`WheelTheme`）。
    static let tierColors: [Color] = tierPaints.map { Color(hex: $0) }
    /// 標準のテーマの立場の色の値（コーラル・アプリコット・レモン・ミント・スカイ・ラベンダー）。
    static let tierPaints: [UInt32] = WheelTheme.standard.paints
    /// 立場の色の上の文字（盤面のラベル・立場の札）。
    static let onTier = Color(hex: 0x22252E)

    /// テーマ `theme` で、上から `rank` 番目（0 始まり）の立場の色。段が色の数より多いときは頭から繰り返す。
    static func tierColor(rank: Int, theme: WheelTheme = .standard) -> Color {
        Color(hex: paint(rank: rank, theme: theme))
    }

    /// テーマ `theme` の `rank` 番目の色の値。
    static func paint(rank: Int, theme: WheelTheme) -> UInt32 {
        let paints = theme.paints
        return paints[((rank % paints.count) + paints.count) % paints.count]
    }

    /// 立場の色を白に寄せた明るい色。同じ立場のスライスが隣り合うとき、1 つおきにこちらで塗って境目を見せる（SPEC §4）。
    static let tierTints: [Color] = tierPaints.map { Color(hex: mix($0, with: 0xFFFFFF, amount: tintAmount)) }
    /// 明るい色の、白に寄せる割合。
    static let tintAmount = 0.38

    /// テーマ `theme` で、上から `rank` 番目の立場の明るい色。
    static func tierTint(rank: Int, theme: WheelTheme = .standard) -> Color {
        Color(hex: mix(paint(rank: rank, theme: theme), with: 0xFFFFFF, amount: tintAmount))
    }

    /// 盤面のスライスの塗り。立場の色で、同じ立場の中の番号 `indexInTier` が奇数なら明るい色にする。
    static func sliceColor(rank: Int, indexInTier: Int, theme: WheelTheme = .standard) -> Color {
        indexInTier.isMultiple(of: 2) ? tierColor(rank: rank, theme: theme) : tierTint(rank: rank, theme: theme)
    }

    // MARK: 盤面

    /// 盤面の外周の縁。
    static let wheelRim = Color(hex: 0x2B2F3B)
    /// スライスの間の線と、中心のハブ。
    static let wheelSeparator = Color(hex: 0xFFFDF8)
    /// 盤面の影。
    static let wheelShadow = Color(light: 0x000000, dark: 0x000000, lightAlpha: 0.16, darkAlpha: 0.5)
    /// 針の影。
    static let pointerShadow = Color(light: 0x000000, dark: 0x000000, lightAlpha: 0.25, darkAlpha: 0.55)
    /// 止まったあと、止まったスライス以外に重ねて沈める色。
    static let sliceDim = Color(hex: 0xFFFDF8).opacity(0.62)
    /// 止まったスライスの縁取り。
    static let stopOutline = Color(hex: 0x2B2F3B)
    /// 縁取りの太さ（基準の直径での pt）。
    static let stopOutlineWidth: CGFloat = 3
    /// 止まったスライスを前に出す倍率。
    static let stopHoldScale: CGFloat = 1.05

    // MARK: 動き

    /// スピンの動き `motion` と同じ長さ・曲線のアニメーション。盤面の回転の補間に使う。
    static func spinAnimation(_ motion: SpinMotion) -> Animation {
        let easing = motion.easing
        return .timingCurve(easing.x1, easing.y1, easing.x2, easing.y2, duration: motion.duration)
    }

    /// 止まったスライスを強調する・解くときの動き。
    static let stopHighlightAnimation = Animation.spring(duration: 0.4, bounce: 0.3)
    /// 結果の文字が現れる動き。
    static let revealAnimation = Animation.spring(duration: 0.45, bounce: 0.35)

    // MARK: 寸法

    enum Layout {
        /// 盤面の直径の上限（pt）。
        static let wheelMaxDiameter: CGFloat = 360
        /// 本文の幅の上限（pt）。iPad で横に広がりすぎないようにする。
        static let contentMaxWidth: CGFloat = 560
        /// 画面の左右の余白（pt）。
        static let screenPadding: CGFloat = 20
        /// スピンのボタンの高さ（pt）。
        static let spinButtonHeight: CGFloat = 56
        /// 盤面の枠からスライスの円までの距離（基準の直径での pt）。外周の縁はこの中に描く。
        static let wheelInset: CGFloat = 14
        /// 針の大きさ（pt）。
        static let pointerWidth: CGFloat = 24
        static let pointerHeight: CGFloat = 28
    }

    /// 色の値 `base` を `other` に `amount`（0...1）だけ寄せた値（sRGB のまま線形に混ぜる）。
    static func mix(_ base: UInt32, with other: UInt32, amount: Double) -> UInt32 {
        func channel(_ shift: UInt32) -> UInt32 {
            let from = Double((base >> shift) & 0xFF)
            let to = Double((other >> shift) & 0xFF)
            return UInt32((from + (to - from) * amount).rounded()) << shift
        }
        return channel(16) | channel(8) | channel(0)
    }

    // MARK: 書体

    /// 文字の書体。同梱の Zen Maru Gothic（`AppFont`）を、テキストスタイルの大きさで Dynamic Type に合わせて引く。
    enum Typography {
        /// テキストスタイルの文字。Dynamic Type でスタイルと同じ割合で拡大する。`weight` を省くとスタイルの既定の太さ（`AppFont.defaultWeight(for:)`）。
        static func font(_ style: Font.TextStyle, weight: Font.Weight? = nil) -> Font {
            let face = AppFont.face(for: weight ?? AppFont.defaultWeight(for: style))
            return .custom(face.postScriptName, size: defaultSize(for: style), relativeTo: style)
        }

        /// 固定の大きさの文字（盤面のラベル・共有画像）。Dynamic Type で大きくしない。
        static func fixed(size: CGFloat, weight: Font.Weight = .regular) -> Font {
            .custom(AppFont.face(for: weight).postScriptName, fixedSize: size)
        }

        /// UIKit で描く文字（画像に焼く文字など）。読めなかったら丸ゴシックのシステムの書体に戻す。
        static func uiFont(size: CGFloat, weight: Font.Weight = .regular) -> UIFont {
            let face = AppFont.face(for: weight)
            if let font = UIFont(name: face.postScriptName, size: size) { return font }
            let system = UIFont.systemFont(ofSize: size, weight: systemWeight(of: face))
            guard let descriptor = system.fontDescriptor.withDesign(.rounded) else { return system }
            return UIFont(descriptor: descriptor, size: size)
        }

        /// ツールバーの文字のボタン（「閉じる」「完了」）。システムの既定と同じ semibold の太さ（Bold のフェイス）にする。
        /// ツールバーのボタンは環境の書体で描かれるので、付けないとアプリの既定（本文の Regular）になる。
        static var barButton: Font { font(.body, weight: .semibold) }

        /// `List` のセクションの見出し。アプリの根の本文の書体を引き継がないよう、システムの見出しと同じ大きさ・太さを明示する
        /// （iOS 26 は本文の semibold、iOS 17・18 は footnote。`UIListContentConfiguration.groupedHeader()` の値）。
        static var listSectionHeader: Font {
            if #available(iOS 26, *) {
                font(.body, weight: .semibold)
            } else {
                font(.footnote)
            }
        }

        /// `List` のセクションの注記（システムと同じ footnote）。
        static var listSectionFooter: Font { font(.footnote) }

        /// スタイルの既定の大きさ（Dynamic Type が標準の `.large` のとき）。数字を書き写さずシステムから引く。
        static func defaultSize(for style: Font.TextStyle) -> CGFloat {
            let traits = UITraitCollection(preferredContentSizeCategory: .large)
            return UIFont.preferredFont(forTextStyle: uiTextStyle(style), compatibleWith: traits).pointSize
        }

        /// SwiftUI のテキストスタイルに対応する UIKit のテキストスタイル。表に無いスタイルは本文として扱う。
        static func uiTextStyle(_ style: Font.TextStyle) -> UIFont.TextStyle {
            uiTextStyles[style] ?? .body
        }

        private static let uiTextStyles: [Font.TextStyle: UIFont.TextStyle] = [
            .largeTitle: .largeTitle,
            .title: .title1,
            .title2: .title2,
            .title3: .title3,
            .headline: .headline,
            .subheadline: .subheadline,
            .callout: .callout,
            .footnote: .footnote,
            .caption: .caption1,
            .caption2: .caption2
        ]

        private static func systemWeight(of face: AppFont.Face) -> UIFont.Weight {
            switch face {
            case .regular: .regular
            case .bold: .bold
            case .black: .black
            }
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    /// 外観（ライト・ダーク）に追従する色。外観は外観のモード（`AppearanceMode`）がウィンドウに当てたもので、自動なら端末の外観設定。
    init(light: UInt32, dark: UInt32, lightAlpha: Double = 1, darkAlpha: Double = 1) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(hex: dark, alpha: darkAlpha)
                : UIColor(hex: light, alpha: lightAlpha)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: Double = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: CGFloat(alpha)
        )
    }
}

extension View {
    /// アプリの既定の書体。`.font` を持たない文字（`Toggle` / `Button` / `TextField` のラベルなど）も同梱の書体の本文にする。
    /// シートは環境を引き継ぐので、アプリの根に 1 回掛ければよい。
    /// `.fontDesign(.rounded)` は掛けない（環境に置くと `Font.custom` の文字までシステムの丸ゴシックに置き換わり、同梱の書体が出ない）。
    func appTypography() -> some View {
        font(Theme.Typography.font(.body))
    }

    /// 設定の「外観」で選んだ外観をアプリ全体（シート・ナビゲーションバー・アラートを含む）に当てる。アプリの根に 1 回掛ける。
    func appAppearance(_ mode: AppearanceMode) -> some View {
        preferredColorScheme(mode.colorScheme)
    }
}
