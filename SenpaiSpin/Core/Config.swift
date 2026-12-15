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

    // MARK: スピン（SPEC §5.2）

    /// 1 回のスピンで回る周回数。
    static let fullSpinRange: ClosedRange<Int> = 4...8
    /// スピンの長さ（秒）。
    static let spinDuration: TimeInterval = 4.5
    /// スピンの曲線（前身のアプリと同じ）。速く回り始めて、長くゆっくり止まる。
    static let spinEasing = CubicBezierCurve(0.15, 0.85, 0.3, 1)
    /// 完了の保険のタイマーを、動きの長さのこの秒数だけ後にする（完了のコールバックが来ないとき向け）。
    static let spinFallbackMargin: TimeInterval = 0.6
    /// 「視差効果を減らす」で、回さずに結果を出すまでの秒。
    static let reducedMotionSpinDuration: TimeInterval = 0.32

    // MARK: 保存の鍵（UserDefaults）。リリースしたら変えない

    /// 外観のモード（`AppearanceMode` の `rawValue`）。
    static let appearanceModeKey = "appearanceMode"
    /// 今の参加者・立場・決め方・お題（`Roster` の JSON。`RosterStore`）。
    static let currentRosterKey = "currentRoster"
}
