import Foundation

/// 立場。参加者を分ける段で、`Roster.tiers` の並び（上から）がそのまま序列になる。
struct Tier: Identifiable, Hashable, Codable, Sendable {
    var id: UUID
    /// 立場の名前（例: 先輩）。
    var name: String

    init(id: UUID = UUID(), name: String) {
        self.id = id
        self.name = name
    }
}

/// 参加者。立場を 1 つ持つ。名前は任意で、空なら立場の名前と番号で呼ぶ（`Roster.displayName(of:)`）。
struct Member: Identifiable, Hashable, Codable, Sendable {
    var id: UUID
    var name: String
    var tierID: Tier.ID

    init(id: UUID = UUID(), name: String = "", tierID: Tier.ID) {
        self.id = id
        self.name = name
        self.tierID = tierID
    }
}

/// グループの中身。立場・参加者・重みの決め方・お題・外した人・前回の人をまとめる（SPEC §2）。
/// 当たりやすさはここから `entries` で求め、隠れた値は持たない。
struct Roster: Hashable, Codable, Sendable {
    /// 立場（上から順）。
    var tiers: [Tier]
    /// 参加者（追加した順）。盤面では立場の順に並べ直す。
    var members: [Member]
    var rule: WeightRule
    /// お題（決める役）。空でもよい。
    var task: String
    /// この回の抽選から外した参加者。
    var excluded: Set<Member.ID>
    /// 前回当たった参加者。
    var lastPicked: Member.ID?

    init(
        tiers: [Tier],
        members: [Member],
        rule: WeightRule = WeightRule(),
        task: String = "",
        excluded: Set<Member.ID> = [],
        lastPicked: Member.ID? = nil
    ) {
        self.tiers = tiers
        self.members = members
        self.rule = rule
        self.task = task
        self.excluded = excluded
        self.lastPicked = lastPicked
    }

    /// 立場 `tierID` の上からの番号（0 始まり）。見つからなければ nil。
    func rank(of tierID: Tier.ID) -> Int? {
        tiers.firstIndex { $0.id == tierID }
    }

    /// 盤面に出す並び（立場の上から順、同じ立場の中は追加した順）で、外していない参加者の項目。
    /// 立場が見つからない参加者は出さない。
    var entries: [WheelEntry] {
        var result: [WheelEntry] = []
        for (rank, tier) in tiers.enumerated() {
            for member in members where member.tierID == tier.id && !excluded.contains(member.id) {
                result.append(
                    WheelEntry(
                        memberID: member.id,
                        tierRank: rank,
                        label: displayName(of: member),
                        weight: weight(of: member, rank: rank),
                        isLastPicked: member.id == lastPicked
                    )
                )
            }
        }
        return result
    }

    /// 参加者の重み（SPEC §3）。立場の重み × 前回の補正。
    func weight(of member: Member) -> Double {
        guard let rank = rank(of: member.tierID) else { return 0 }
        return weight(of: member, rank: rank)
    }

    private func weight(of member: Member, rank: Int) -> Double {
        let base = rule.tierWeight(rank: rank, tierCount: tiers.count)
        let lightened = rule.lightenLastPicked && member.id == lastPicked
        return lightened ? base * WeightRule.lastPickedFactor : base
    }

    /// 参加者の呼び名。名前が空（空白だけを含む）なら「立場の名前 番号」で、番号は同じ立場の中で追加した順に 1 から振る
    /// （外した人も数えるので、外しても番号は変わらない）。
    func displayName(of member: Member) -> String {
        let trimmed = member.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty else { return trimmed }
        let tierName = tiers.first { $0.id == member.tierID }?.name ?? ""
        let sameTier = members.filter { $0.tierID == member.tierID }
        let number = (sameTier.firstIndex { $0.id == member.id } ?? 0) + 1
        return "\(tierName) \(number)"
    }

    /// 盤面に出せる人数がそろっているか（外していない参加者が 2 人以上）。
    var canSpin: Bool {
        entries.count >= 2
    }
}

/// 盤面の 1 スライス分の項目。描画・抽選・共有に渡すのはこれだけで、当たりやすさは `weight` だけで決まる。
struct WheelEntry: Identifiable, Hashable, Sendable {
    let memberID: Member.ID
    /// 立場の上からの番号。色を引く。
    let tierRank: Int
    let label: String
    let weight: Double
    /// 前回当たった人か（印を出す）。
    let isLastPicked: Bool

    var id: Member.ID { memberID }
}

extension Roster {
    /// 最初の起動で始める「先輩・後輩」（先輩 1・同期 2・後輩 2、名前は空。SPEC §7.1）。
    /// 立場の名前は表示の言語に合わせて呼ぶ側が渡す（`L10n.starterTierNames`）。`counts` は上の段からの人数。
    static func starter(tierNames: [String], counts: [Int] = Config.starterMemberCounts) -> Roster {
        let tiers = tierNames.map { Tier(name: $0) }
        let members = zip(tiers, counts).flatMap { tier, count in
            (0..<max(count, 0)).map { _ in Member(tierID: tier.id) }
        }
        return Roster(tiers: tiers, members: members)
    }
}

extension [WheelEntry] {
    /// 各項目が、同じ立場の中で何番目か（0 始まり）。盤面の塗りを同じ立場の中で交互に変えるのに使う（SPEC §4）。
    var indicesInTier: [Int] {
        var counts: [Int: Int] = [:]
        return map { entry in
            let index = counts[entry.tierRank, default: 0]
            counts[entry.tierRank] = index + 1
            return index
        }
    }
}
