import Foundation

/// 今の参加者・立場・決め方・お題を端末に保存する（`UserDefaults` に JSON で 1 つ）。次の起動で同じ状態から始める。
/// 名前を付けたグループの保存（SPEC §8）は別に持つ。
struct RosterStore {
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// 保存した状態。無い・読めない・立場が 1 つも無いときは nil。立場の見つからない参加者は落とす。
    func load() -> Roster? {
        guard let data = defaults.data(forKey: Config.currentRosterKey),
              var roster = try? JSONDecoder().decode(Roster.self, from: data),
              !roster.tiers.isEmpty
        else { return nil }
        let tierIDs = Set(roster.tiers.map(\.id))
        roster.members.removeAll { !tierIDs.contains($0.tierID) }
        let memberIDs = Set(roster.members.map(\.id))
        roster.excluded.formIntersection(memberIDs)
        if let lastPicked = roster.lastPicked, !memberIDs.contains(lastPicked) {
            roster.lastPicked = nil
        }
        return roster
    }

    func save(_ roster: Roster) {
        guard let data = try? JSONEncoder().encode(roster) else { return }
        defaults.set(data, forKey: Config.currentRosterKey)
    }
}
