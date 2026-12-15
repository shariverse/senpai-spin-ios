import Foundation
import Observation

/// ホーム画面の状態。参加者（`Roster`）・盤面の回転・スピンと結果を持つ。
///
/// 止まる位置は `RouletteMath.draw` が盤面全体から一様に選び、その位置のスライスを結果にする（SPEC §5.1）。
/// 回転の補間は View の `withAnimation` に任せ、ここは行き先の回転角と動き（`motion`）を決めるだけにする。
@MainActor
@Observable
final class HomeModel {
    private(set) var roster: Roster

    /// 累積の回転角（度）。View がアニメーションの中で書き込む。
    var rotation: Double = 0
    private(set) var spinning = false
    /// 止まった結果。次のスピンを始めたら消す。
    private(set) var outcome: SpinOutcome?
    /// 始めたスピンの回数。同じ人が続けて当たっても結果の表示を出し直すための識別子に使う。
    private(set) var spinCount = 0
    /// いま（または直前）の回転の動き。View の補間と完了の保険はこの動きを共有する。
    private(set) var motion = SpinMotion.idle

    /// スピンの乱数の取得元（止まる位置 → 周回数の順に引く）。テストで決まった列に差し替える。
    @ObservationIgnored var randomSource = AnyRandomNumberGenerator(SystemRandomNumberGenerator())

    private var pendingOutcome: SpinOutcome?
    private var fallbackTask: Task<Void, Never>?

    init(roster: Roster) {
        self.roster = roster
    }

    /// 盤面に出す項目（外していない参加者を立場の上から順に）。
    var entries: [WheelEntry] { roster.entries }

    /// 盤面のスライスの境目。
    var layout: SliceLayout { SliceLayout(entries: entries) }

    /// いま回せるか（回っていない・外していない参加者が 2 人以上）。
    var canSpin: Bool { !spinning && roster.canSpin }

    /// スピンを始めて、行き先の累積回転角を返す。回せないときは nil。
    /// 結果は開始時に決まり、`finishSpin()` で表に出す。`reducedMotion` のときは回さずに結果を出すので、
    /// View は返した角度をアニメーションなしで書き、保険のタイマー（`Config.reducedMotionSpinDuration`）が完了させる。
    func beginSpin(reducedMotion: Bool, fullSpins: Int? = nil, direction: SpinDirection = .clockwise) -> Double? {
        guard canSpin else { return nil }
        let entries = roster.entries
        let layout = SliceLayout(entries: entries)
        let draw = if let fullSpins {
            RouletteMath.draw(current: rotation, layout: layout, fullSpins: fullSpins, direction: direction, using: &randomSource)
        } else {
            RouletteMath.draw(current: rotation, layout: layout, direction: direction, using: &randomSource)
        }
        pendingOutcome = SpinOutcome(index: draw.index, entry: entries[draw.index])
        outcome = nil
        spinning = true
        spinCount += 1
        motion = SpinMotion(from: rotation, to: draw.rotation, duration: Config.spinDuration, easing: Config.spinEasing)

        // 完了コールバックが来ない環境（バックグラウンドなど）向けの保険
        fallbackTask?.cancel()
        let wait = reducedMotion ? Config.reducedMotionSpinDuration : motion.fallback
        fallbackTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(wait))
            guard !Task.isCancelled else { return }
            self?.finishSpin()
        }
        return draw.rotation
    }

    /// スピンを終えて結果を出す。補間の完了と保険のタイマーのどちらから呼ばれてもよい（2 回目は何もしない）。
    func finishSpin() {
        fallbackTask?.cancel()
        fallbackTask = nil
        spinning = false
        guard let pendingOutcome else { return }
        outcome = pendingOutcome
        self.pendingOutcome = nil
    }
}
