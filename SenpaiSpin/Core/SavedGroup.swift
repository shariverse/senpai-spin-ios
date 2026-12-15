import Foundation

/// 名前を付けて保存したグループ（SPEC §8）。立場・参加者・向き・差のつけ方・お題・前回の人を持つ（外した人は持たない）。
struct SavedGroup: Identifiable, Hashable, Codable, Sendable {
    var id: UUID
    var name: String
    var roster: Roster
    var savedAt: Date

    init(id: UUID = UUID(), name: String, roster: Roster, savedAt: Date = Date()) {
        self.id = id
        self.name = Roster.clipped(name.trimmingCharacters(in: .whitespacesAndNewlines))
        var snapshot = roster
        snapshot.excluded = []
        self.roster = snapshot
        self.savedAt = savedAt
    }
}

/// 保存できるグループの数の決まり。無料は `Config.freeGroupLimit` 個まで、Pro は上限なし。
enum GroupLimit {
    /// 今 `count` 個保存していて、もう 1 つ保存できるか。
    static func canSaveMore(count: Int, isPro: Bool) -> Bool {
        isPro || count < Config.freeGroupLimit
    }
}

/// グループを端末に保存する（`UserDefaults` に JSON の配列で 1 つ）。サーバーには送らない。
struct GroupStore {
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// 保存したグループ（保存した順）。無い・読めないときは空。立場の無いグループは落とす。
    func load() -> [SavedGroup] {
        guard let data = defaults.data(forKey: Config.savedGroupsKey),
              let groups = try? JSONDecoder().decode([SavedGroup].self, from: data)
        else { return [] }
        return groups.filter { !$0.roster.tiers.isEmpty }
    }

    func save(_ groups: [SavedGroup]) {
        guard let data = try? JSONEncoder().encode(groups) else { return }
        defaults.set(data, forKey: Config.savedGroupsKey)
    }
}
