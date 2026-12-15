import Foundation

/// 立場と参加者の編集（SPEC §7.2）。上限・下限と名前の長さはここで守り、View は呼ぶだけにする。
extension Roster {
    /// 参加者を足せるか（全体で `Config.maxMembers` 人まで）。
    var canAddMember: Bool { members.count < Config.maxMembers }
    /// 立場を足せるか（`Config.maxTiers` 段まで）。
    var canAddTier: Bool { tiers.count < Config.maxTiers }
    /// 立場を消せるか（1 段は残す）。
    var canRemoveTier: Bool { tiers.count > 1 }

    /// 立場 `tierID` の参加者（追加した順）。
    func members(in tierID: Tier.ID) -> [Member] {
        members.filter { $0.tierID == tierID }
    }

    /// 立場 `tierID` に参加者を足して、その id を返す。上限に達している・立場が無いときは何もせず nil。
    @discardableResult
    mutating func addMember(to tierID: Tier.ID, name: String = "") -> Member.ID? {
        guard canAddMember, tiers.contains(where: { $0.id == tierID }) else { return nil }
        let member = Member(name: Self.clipped(name), tierID: tierID)
        members.append(member)
        return member.id
    }

    /// 参加者を消す。外した人・前回の人の記録からも消す。
    mutating func removeMember(_ id: Member.ID) {
        members.removeAll { $0.id == id }
        excluded.remove(id)
        if lastPicked == id { lastPicked = nil }
    }

    /// 参加者の名前を変える。`Config.maxNameLength` 文字を超える分は切る（空でもよい）。
    mutating func renameMember(_ id: Member.ID, to name: String) {
        guard let index = members.firstIndex(where: { $0.id == id }) else { return }
        members[index].name = Self.clipped(name)
    }

    /// いちばん下に立場を足して、その id を返す。上限に達しているときは何もせず nil。
    @discardableResult
    mutating func addTier(named name: String) -> Tier.ID? {
        guard canAddTier else { return nil }
        let tier = Tier(name: Self.clipped(name))
        tiers.append(tier)
        return tier.id
    }

    /// 立場を消す。その立場の参加者も消す。1 段しか無いときは何もしない。
    mutating func removeTier(_ id: Tier.ID) {
        guard canRemoveTier else { return }
        for member in members(in: id) {
            removeMember(member.id)
        }
        tiers.removeAll { $0.id == id }
    }

    /// 立場の名前を変える。前後の空白を除いて空なら変えない（「先輩 1」のような呼び名の元になるため）。
    mutating func renameTier(_ id: Tier.ID, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = tiers.firstIndex(where: { $0.id == id }) else { return }
        tiers[index].name = Self.clipped(trimmed)
    }

    /// 立場を並べ替える（`List` の `onMove` と同じ引数）。上からの順がそのまま序列になる。
    mutating func moveTiers(fromOffsets source: IndexSet, toOffset destination: Int) {
        let moving = source.map { tiers[$0] }
        for index in source.sorted(by: >) {
            tiers.remove(at: index)
        }
        let target = destination - source.count { $0 < destination }
        tiers.insert(contentsOf: moving, at: min(max(target, 0), tiers.count))
    }

    /// この回の抽選から外す（「外して次を決める」）。盤面には出さず、一覧では薄く出す。
    mutating func exclude(_ id: Member.ID) {
        guard members.contains(where: { $0.id == id }) else { return }
        excluded.insert(id)
    }

    /// 外した人を戻す。
    mutating func restore(_ id: Member.ID) {
        excluded.remove(id)
    }

    /// 外した人を全員戻す。
    mutating func restoreAll() {
        excluded.removeAll()
    }

    /// 名前を `Config.maxNameLength` 文字までに切る。
    static func clipped(_ name: String) -> String {
        String(name.prefix(Config.maxNameLength))
    }
}
