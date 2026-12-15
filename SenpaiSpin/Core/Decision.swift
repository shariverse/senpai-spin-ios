import Foundation

/// 決まったこと 1 つ（お題と当たった人）。結果の下の「決まったこと」の一覧に、決まった順に並べる（SPEC §6）。
/// 「みんなを戻す」で消す。端末には保存しない。
struct Decision: Identifiable, Equatable, Sendable {
    let id: UUID
    /// お題（空なら見出しは「決定！」）。
    let task: String
    let memberID: Member.ID
    let label: String
    let tierRank: Int

    init(id: UUID = UUID(), task: String, outcome: SpinOutcome) {
        self.id = id
        self.task = task
        memberID = outcome.memberID
        label = outcome.label
        tierRank = outcome.tierRank
    }
}
