import Foundation
import SwiftUI

/// アプリ全体の定数。数値を変えたら `docs/SPEC.md` も直す。
enum Config {
    /// 参加者の人数の下限と上限（SPEC §7.2）。
    static let minMembers = 2
    static let maxMembers = 24
    /// 立場の段の数の上限（SPEC §7.2）。
    static let maxTiers = 6
    /// 名前・お題・立場の名前・グループの名前の文字数の上限。
    static let maxNameLength = 20
    /// 無料で保存できるグループの数（SPEC §8。Pro は上限なし）。
    static let freeGroupLimit = 3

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

    // MARK: フリック（SPEC §5.2。前身のアプリと同じ値）

    /// フリックをスピンとみなす角速度（度/秒）の下限。これ未満では惰性で少し回すだけ（`FlickCoast`）。
    static let flickMinAngularVelocity: Double = 240
    /// これ以上の角速度で周回数が最大になる（度/秒）。
    static let flickMaxAngularVelocity: Double = 1_800
    /// 惰性で回る角度の係数（秒）。回る角度 = 離した角速度 × これ。
    static let flickCoastFactor: TimeInterval = 0.25
    /// 惰性で回る角度の上限と下限（度）。
    static let flickCoastMaxAngle: Double = 60
    static let flickCoastMinAngle: Double = 3
    /// 盤面の中心からこれより近いところは角度が定まらないので、指の動きを数えない（pt）。
    static let flickDeadZoneRadius: Double = 24
    /// フリックの角速度を測る、指を離す直前の窓（秒）。
    static let flickSampleWindow: TimeInterval = 0.15

    // MARK: 音と触覚（SPEC §5.3）

    /// 回転音を鳴らす間隔の下限（秒）。これより詰まった境目は間引く（序盤の速いところ）。
    static let clickMinInterval: TimeInterval = 0.032
    /// 回転音の音量。
    static let clickGain: Float = 0.7
    /// 決まり音の音量。
    static let chimeGain: Float = 0.5
    /// 境目ごとの触覚の間隔の下限（秒）。
    static let hapticMinInterval: TimeInterval = 0.06
    /// 回し始めの触覚の強さ。
    static let hapticSpinStartWeight: SensoryFeedback.Weight = .medium
    /// 指で動かしている間の境目の触覚の強さ（スピン中の刻みより強め）。
    static let hapticDragBoundaryWeight: SensoryFeedback.Weight = .medium

    // MARK: 前回の人（SPEC §7.4）

    /// 結果が出てから、前回の人のスライスを縮め始めるまでの秒（止まったスライスを見せてから縮める）。
    static let lastPickedSettleDelay: TimeInterval = 0.9
    /// 前回の人のスライスを縮める長さ（秒）。盤面の回転も同じ長さ・曲線で動かし、針をその人のスライスの中に残す。
    static let lastPickedSettleDuration: TimeInterval = 0.6
    /// 縮める動きの曲線（ease-in-out）。
    static let settleEasing = CubicBezierCurve(0.42, 0, 0.58, 1)

    // MARK: 保存の鍵（UserDefaults）。リリースしたら変えない

    /// 外観のモード（`AppearanceMode` の `rawValue`）。
    static let appearanceModeKey = "appearanceMode"
    /// 今の参加者・立場・決め方・お題（`Roster` の JSON。`RosterStore`）。
    static let currentRosterKey = "currentRoster"
    /// 名前を付けて保存したグループ（`[SavedGroup]` の JSON。`GroupStore`）。
    static let savedGroupsKey = "savedGroups"
    /// 盤面のテーマ（`WheelTheme` の `rawValue`。標準以外は Pro のときだけ効く）。
    static let wheelThemeKey = "wheelTheme"
    /// 効果音の ON / OFF（既定は ON）。
    static let soundEnabledKey = "soundEnabled"
    /// 結果の演出（紙吹雪とはんこ）の ON / OFF（既定は ON）。
    static let effectsEnabledKey = "effectsEnabled"
    /// 触覚の ON / OFF（既定は ON）。
    static let hapticsEnabledKey = "hapticsEnabled"
}
