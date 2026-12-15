import Foundation

/// スピンの結果。止まったスライスの添字・参加者・呼び名・立場の段を持つ
/// （結果の色を止まったスライスの立場の色に合わせ、同じ名前の人がいても取り違えない）。
struct SpinOutcome: Equatable, Sendable {
    /// 止まったスライスの、盤面の並び（`Roster.entries`）での添字。
    let index: Int
    let memberID: Member.ID
    /// 呼び名（名前が空なら「先輩 1」）。
    let label: String
    /// 立場の上からの番号。
    let tierRank: Int

    init(index: Int, entry: WheelEntry) {
        self.index = index
        memberID = entry.memberID
        label = entry.label
        tierRank = entry.tierRank
    }
}
