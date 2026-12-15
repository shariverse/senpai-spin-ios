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
    /// 決まったこと（決まった順）。「みんなを戻す」で消す。保存しない。
    private(set) var decisions: [Decision] = []
    /// スピン中に回転音を鳴らす時刻（開始からの秒）。View が再生に渡す。「視差効果を減らす」では空。
    private(set) var clickTimes: [TimeInterval] = []
    /// スピン中に針が境目を越えた回数（間引いたあと）。境目ごとの触覚のトリガで、戻さない。
    private(set) var boundaryTick = 0
    /// 直前のスピンで回った角度（度）。共有動画で同じだけ回して見せる。
    private(set) var lastSpinDistance: Double = 0

    /// スピンの乱数の取得元（止まる位置 → 周回数の順に引く）。テストで決まった列に差し替える。
    @ObservationIgnored var randomSource = AnyRandomNumberGenerator(SystemRandomNumberGenerator())

    private var pendingOutcome: SpinOutcome?
    /// 「前回の人は当たりにくく」が ON のとき、まだ盤面に反映していない前回の人。
    /// 結果が出てすぐに広さを変えると、止まった位置と結果が食い違って見えるので、少し待ってから `applyPendingLastPicked()` で反映する。
    private var pendingLastPicked: Member.ID?
    private var fallbackTask: Task<Void, Never>?
    private var tickTask: Task<Void, Never>?
    /// 参加者の保存先。nil なら保存しない（プレビュー・テスト・撮影モード）。
    private let store: RosterStore?

    init(roster: Roster, store: RosterStore? = nil) {
        self.roster = roster
        self.store = store
    }

    /// 保存した状態から始める。無ければ最初のテンプレート（先輩・後輩）。
    convenience init(store: RosterStore) {
        let roster = store.load() ?? Roster(
            template: RosterTemplate.starter, tierNames: L10n.tierNames(for: RosterTemplate.starter)
        )
        self.init(roster: roster, store: store)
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
        // 前回の人をまだ盤面に反映していなければ、回す前に反映する（抽選は新しい広さで行う）
        applyPendingLastPicked()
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
        lastSpinDistance = draw.rotation - rotation

        // 補間中の角度は observable でないので、境目を越える時刻を先に求めておく（境目は重みで不等間隔）。
        // 「視差効果を減らす」では盤面が回らないので鳴らさず、刻まない
        clickTimes = reducedMotion ? [] : motion.boundaryCrossings(layout: layout, minInterval: Config.clickMinInterval)
        tickTask?.cancel()
        let crossings = reducedMotion ? [] : motion.boundaryCrossings(layout: layout, minInterval: Config.hapticMinInterval)
        tickTask = TickScheduler.run(at: crossings) { [weak self] in self?.boundaryTick += 1 }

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

    // MARK: 編集（SPEC §7）

    /// いま編集できるか（回っている間は編集しない）。
    var canEdit: Bool { !spinning }

    func addMember(to tierID: Tier.ID) {
        edit { $0.addMember(to: tierID) }
    }

    func removeMember(_ id: Member.ID) {
        edit { $0.removeMember(id) }
    }

    func renameMember(_ id: Member.ID, to name: String) {
        guard roster.members.first(where: { $0.id == id })?.name != Roster.clipped(name) else { return }
        edit { $0.renameMember(id, to: name) }
    }

    func addTier() {
        edit { $0.addTier(named: L10n.newTierName($0.tiers.count + 1)) }
    }

    func removeTier(_ id: Tier.ID) {
        edit { $0.removeTier(id) }
    }

    func renameTier(_ id: Tier.ID, to name: String) {
        edit { $0.renameTier(id, to: name) }
    }

    func moveTiers(fromOffsets source: IndexSet, toOffset destination: Int) {
        edit { $0.moveTiers(fromOffsets: source, toOffset: destination) }
    }

    /// テンプレートの立場と人数に置き換える（お題は残す）。
    func apply(_ template: RosterTemplate) {
        edit { $0 = Roster(template: template, tierNames: L10n.tierNames(for: template), task: $0.task) }
    }

    /// 当たりやすい側（上ほど / 下ほど / みんな同じ）を変える。
    func setDirection(_ direction: WeightDirection) {
        edit { $0.rule.direction = direction }
    }

    /// 差のつけ方を変える。
    func setStrength(_ strength: WeightStrength) {
        edit { $0.rule.strength = strength }
    }

    /// お題を変える。盤面は変わらないので、表示中の結果は消さない（見出しだけ新しいお題になる）。
    func setTask(_ text: String) {
        guard canEdit else { return }
        var next = roster
        next.setTask(text)
        guard next != roster else { return }
        roster = next
        store?.save(next)
    }

    /// 参加者を変えて保存する。盤面が変わるので、表示中の結果は消す。回っている間は何もしない。
    private func edit(_ change: (inout Roster) -> Void) {
        guard canEdit else { return }
        var next = roster
        // 反映待ちの前回の人があれば先に取り込む（結果は消すので、回転角は合わせない）
        if let pending = pendingLastPicked {
            next.lastPicked = pending
            pendingLastPicked = nil
        }
        change(&next)
        guard next != roster else { return }
        roster = next
        outcome = nil
        store?.save(next)
    }

    /// スピンを終えて結果を出す。補間の完了と保険のタイマーのどちらから呼ばれてもよい（2 回目は何もしない）。
    /// 当たった人を決まったことに足し、「前回の人」として覚える。「前回の人は当たりにくく」が ON なら盤面の広さが変わるので、
    /// すぐには反映せず `pendingLastPicked` に置く（View が少し待ってから `applyPendingLastPicked()` を呼ぶ）。
    func finishSpin() {
        fallbackTask?.cancel()
        fallbackTask = nil
        tickTask?.cancel()
        tickTask = nil
        spinning = false
        guard let pendingOutcome else { return }
        outcome = pendingOutcome
        self.pendingOutcome = nil
        decisions.append(Decision(task: roster.task, outcome: pendingOutcome))
        if roster.rule.lightenLastPicked && roster.lastPicked != pendingOutcome.memberID {
            pendingLastPicked = pendingOutcome.memberID
        } else {
            pendingLastPicked = nil
            roster.lastPicked = pendingOutcome.memberID
            store?.save(roster)
        }
    }

    /// 前回の人の反映が残っているか（View が少し待ってから `applyPendingLastPicked()` を呼ぶ）。
    var hasPendingLastPicked: Bool { pendingLastPicked != nil }

    /// 残っている前回の人を盤面に反映する。広さが変わっても針が当たった人のスライスの中に残るよう、回転角を
    /// `SliceLayout.rotationKeeping` で合わせ、`motion` をその短い動き（`Config.lastPickedSettleDuration`）にする。
    /// View は同じ長さ・曲線の `withAnimation` の中で呼ぶ（スライスの角度と回転が一緒に動く）。結果は消さない。
    func applyPendingLastPicked() {
        guard let id = pendingLastPicked else { return }
        pendingLastPicked = nil
        var next = roster
        next.lastPicked = id
        if let outcome, !spinning {
            let target = layout.rotationKeeping(index: outcome.index, at: rotation, in: SliceLayout(entries: next.entries))
            motion = SpinMotion(from: rotation, to: target, duration: Config.lastPickedSettleDuration, easing: Config.settleEasing)
            rotation = target
        }
        roster = next
        store?.save(next)
    }

    // MARK: 結果のあと（SPEC §6）

    /// 当たった人を外し、お題を `nextTask` にする（「外して次を決める」）。続けて回すのは View。結果は消す。
    func excludeWinner(nextTask: String) {
        guard let outcome, canEdit else { return }
        edit {
            $0.exclude(outcome.memberID)
            $0.setTask(nextTask)
        }
    }

    /// 保存したグループの中身に置き換える（外した人は戻し、決まったことは消す）。
    func load(_ group: SavedGroup) {
        guard canEdit else { return }
        decisions = []
        edit {
            $0 = group.roster
            $0.excluded = []
        }
    }

    /// 外した人を戻す。
    func restore(_ id: Member.ID) {
        edit { $0.restore(id) }
    }

    /// 外した人を全員戻し、決まったことを消す。
    func restoreAll() {
        guard canEdit else { return }
        decisions = []
        edit { $0.restoreAll() }
    }

    /// 「前回の人は当たりにくく」を切り替える。
    func setLightenLastPicked(_ isOn: Bool) {
        edit { $0.rule.lightenLastPicked = isOn }
    }
}
