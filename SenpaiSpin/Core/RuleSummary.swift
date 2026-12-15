import Foundation

/// 立場 1 つ分の当たりやすさの内訳（SPEC §4。ルールの 1 文を押すと出す）。
struct TierShare: Identifiable, Equatable, Sendable {
    let tierID: Tier.ID
    /// 上からの番号。色を引く。
    let rank: Int
    let name: String
    /// 盤面に出ている（外していない）人数。
    let headcount: Int
    /// この立場の 1 人あたりの当たる確率（0...1。前回の人を当たりにくくした分は含めない）。
    let perPerson: Double
    /// この立場の人のだれかが当たる確率（0...1）。
    let total: Double

    var id: Tier.ID { tierID }
}

/// ルールの 1 文の中身（文に直すのは `L10n.ruleSentence`）。
enum RuleKind: Equatable, Sendable {
    /// みんな同じ（向きが「みんな同じ」か、立場が 1 段だけ）。
    case even
    /// 名前 `tierName` の立場（上ほどなら最上段、下ほどなら最下段）ほど当たりやすい。差のつけ方は `strength`。
    case favors(tierName: String, strength: WeightStrength)
}

extension Roster {
    /// 立場ごとの内訳（上から）。合計が 0（盤面に出ている人がいない）なら確率は 0。
    var tierShares: [TierShare] {
        let entries = entries
        let sum = entries.reduce(0) { $0 + $1.weight }
        return tiers.enumerated().map { rank, tier in
            let inTier = entries.filter { $0.tierRank == rank }
            let base = rule.tierWeight(rank: rank, tierCount: tiers.count)
            return TierShare(
                tierID: tier.id,
                rank: rank,
                name: tier.name,
                headcount: inTier.count,
                perPerson: sum > 0 ? base / sum : 0,
                total: sum > 0 ? inTier.reduce(0) { $0 + $1.weight } / sum : 0
            )
        }
    }

    /// ルールの 1 文の中身。
    var ruleKind: RuleKind {
        guard tiers.count > 1, let top = tiers.first, let bottom = tiers.last else { return .even }
        switch rule.direction {
        case .even: return .even
        case .seniorsMore: return .favors(tierName: top.name, strength: rule.strength)
        case .juniorsMore: return .favors(tierName: bottom.name, strength: rule.strength)
        }
    }

    /// 差のつけ方を選べるか（向きが「みんな同じ」でなく、立場が 2 段以上）。
    var usesStrength: Bool { ruleKind != .even }

    /// お題を変える（`Config.maxNameLength` 文字まで）。
    mutating func setTask(_ text: String) {
        task = Self.clipped(text)
    }
}
