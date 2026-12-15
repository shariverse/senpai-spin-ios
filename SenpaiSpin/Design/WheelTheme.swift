import SwiftUI

/// 盤面のテーマ（立場の色の組。SPEC §10.1）。標準は無料、ほかは Pro。
/// 色は立場の見分けだけに使い、重みの大小は表さない。どのテーマも、上に置く文字（`Theme.onTier`）との
/// コントラスト比 4.5:1 以上を `ThemeContrastTests` で確かめる。保存値は `rawValue` なので、名前を変えない。
enum WheelTheme: String, CaseIterable, Identifiable, Sendable {
    /// 標準（コーラル・アプリコット・レモン・ミント・スカイ・ラベンダー）。
    case standard
    /// ビビッド（はっきりした色）。
    case vivid
    /// さくら（淡い春の色）。
    case sakura
    /// 和（日本の伝統色: 薄紅・山吹・若草・浅葱・藤・香色）。
    case washi

    var id: String { rawValue }

    /// 未設定のときの値。
    static let `default` = WheelTheme.standard

    /// 保存値から読む。未設定・読めない値は標準。
    init(storedValue: String?) {
        self = storedValue.flatMap(WheelTheme.init(rawValue:)) ?? .default
    }

    /// Pro で使えるテーマか。
    var isPro: Bool { self != .standard }

    /// 立場の色の値（上の段から 6 つ。段は最大 `Config.maxTiers`）。
    var paints: [UInt32] {
        switch self {
        case .standard: [0xFF8E7F, 0xFFB561, 0xF5D547, 0x7ED6A0, 0x7CC2EE, 0xBBA5F0]
        case .vivid: [0xFF5A5F, 0xFF9F1C, 0xFFD60A, 0x2EC4B6, 0x4D9BFF, 0xB07CFF]
        case .sakura: [0xFFB7C5, 0xFFD6A5, 0xFDF1A6, 0xCDEFC0, 0xA9E4F5, 0xD7C8FF]
        case .washi: [0xE89A93, 0xF2C46D, 0xB8D08A, 0x8FC1D4, 0xC3A6CB, 0xE2C6A0]
        }
    }
}

extension EnvironmentValues {
    /// 今の盤面のテーマ。アプリの根が、Pro なら設定の値、そうでなければ標準を入れる。共有画像・動画を焼くときも同じ値を入れる。
    @Entry var wheelTheme: WheelTheme = .standard
}
