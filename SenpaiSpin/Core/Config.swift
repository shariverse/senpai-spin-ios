import Foundation

/// アプリ全体の定数。数値を変えたら `docs/SPEC.md` も直す。
enum Config {
    /// 参加者の人数の下限と上限（SPEC §7.2）。
    static let minMembers = 2
    static let maxMembers = 24
    /// 立場の段の数の上限（SPEC §7.2）。
    static let maxTiers = 6
    /// 名前・お題・立場の名前の文字数の上限。
    static let maxNameLength = 20

    /// 1 回のスピンで回る周回数（SPEC §5.2）。
    static let fullSpinRange: ClosedRange<Int> = 4...8

    // MARK: 保存の鍵（UserDefaults）。リリースしたら変えない

    /// 外観のモード（`AppearanceMode` の `rawValue`）。
    static let appearanceModeKey = "appearanceMode"
}
