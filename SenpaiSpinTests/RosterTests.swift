import Foundation
@testable import SenpaiSpin
import Testing

struct RosterTests {
    /// 先輩 1 人・同期 2 人・後輩 3 人（SPEC §3 の例）。
    private func sampleRoster(rule: WeightRule = WeightRule()) -> (roster: Roster, members: [Member]) {
        let tiers = [Tier(name: "先輩"), Tier(name: "同期"), Tier(name: "後輩")]
        let members = [
            Member(name: "田中", tierID: tiers[0].id),
            Member(tierID: tiers[2].id),
            Member(name: "鈴木", tierID: tiers[1].id),
            Member(tierID: tiers[2].id),
            Member(name: "  ", tierID: tiers[1].id),
            Member(name: "佐藤", tierID: tiers[2].id)
        ]
        return (Roster(tiers: tiers, members: members, rule: rule), members)
    }

    @Test("盤面の並びは立場の上から順で同じ立場の中は追加した順") func entriesOrderedByTier() {
        let roster = sampleRoster().roster
        #expect(roster.entries.map(\.label) == ["田中", "鈴木", "同期 2", "後輩 1", "後輩 2", "佐藤"])
        #expect(roster.entries.map(\.tierRank) == [0, 1, 1, 2, 2, 2])
    }

    @Test("重みと確率がSPECの例どおり") func weightsMatchSpecExample() {
        let roster = sampleRoster().roster
        let entries = roster.entries
        #expect(entries.map(\.weight) == [3, 2, 2, 1, 1, 1])
        let layout = SliceLayout(entries: entries)
        #expect(abs(layout.probability(at: 0) - 0.3) < 1e-12)
        #expect(abs(layout.probability(at: 5) - 0.1) < 1e-12)
    }

    @Test("名前が空の人は立場の名前と番号で呼び外しても番号は変わらない") func unnamedMembersAreNumbered() {
        let sample = sampleRoster()
        var roster = sample.roster
        let members = sample.members
        roster.excluded = [members[1].id]
        #expect(roster.entries.map(\.label) == ["田中", "鈴木", "同期 2", "後輩 2", "佐藤"])
        #expect(roster.displayName(of: members[1]) == "後輩 1")
    }

    @Test("外した人は盤面に出ない") func excludedMembersAreHidden() {
        let sample = sampleRoster()
        var roster = sample.roster
        let members = sample.members
        roster.excluded = [members[0].id, members[2].id]
        #expect(!roster.entries.contains { $0.memberID == members[0].id })
        #expect(roster.entries.count == 4)
    }

    @Test("人のいない段も1段と数えるので外してもほかの人の重みは変わらない") func excludingKeepsOtherWeights() {
        let sample = sampleRoster()
        var roster = sample.roster
        roster.excluded = [sample.members[0].id]
        #expect(roster.entries.map(\.weight) == [2, 2, 1, 1, 1])
    }

    @Test("前回の人を当たりにくくするのはONのときだけ") func lastPickedIsLightenedOnlyWhenOn() {
        let sample = sampleRoster()
        var roster = sample.roster
        let members = sample.members
        roster.lastPicked = members[0].id
        #expect(roster.weight(of: members[0]) == 3)
        #expect(roster.entries.first?.isLastPicked == true)

        roster.rule.lightenLastPicked = true
        #expect(roster.weight(of: members[0]) == 1.5)
        #expect(roster.weight(of: members[2]) == 2)
    }

    @Test("立場が見つからない参加者は盤面に出ず重みは0") func memberWithoutTierIsHidden() {
        var roster = sampleRoster().roster
        let stray = Member(name: "迷子", tierID: UUID())
        roster.members.append(stray)
        #expect(!roster.entries.contains { $0.memberID == stray.id })
        #expect(roster.weight(of: stray) == 0)
    }

    @Test("外していない人が2人以上いれば回せる") func canSpinWithTwoMembers() {
        let sample = sampleRoster()
        var roster = sample.roster
        let members = sample.members
        #expect(roster.canSpin)
        roster.excluded = Set(members.dropFirst().map(\.id))
        #expect(!roster.canSpin)
    }

    @Test("保存して読み戻しても同じ") func roundTripsThroughJSON() throws {
        let rule = WeightRule(direction: .juniorsMore, strength: .gentle, lightenLastPicked: true)
        let sample = sampleRoster(rule: rule)
        var roster = sample.roster
        let members = sample.members
        roster.task = "幹事"
        roster.excluded = [members[3].id]
        roster.lastPicked = members[4].id
        let data = try JSONEncoder().encode(roster)
        #expect(try JSONDecoder().decode(Roster.self, from: data) == roster)
    }

    @Test("最初の起動は先輩1・同期2・後輩2で名前は空") func starterRoster() {
        let roster = Roster(template: .senpaiKohai, tierNames: ["先輩", "同期", "後輩"])
        #expect(roster.tiers.map(\.name) == ["先輩", "同期", "後輩"])
        #expect(roster.entries.map(\.label) == ["先輩 1", "同期 1", "同期 2", "後輩 1", "後輩 2"])
        #expect(roster.entries.map(\.weight) == [3, 2, 2, 1, 1])
        #expect(roster.rule == WeightRule())
        #expect(roster.task.isEmpty)
        #expect(roster.canSpin)
    }

    @Test("同じ立場の中の番号は立場ごとに0から数える") func indicesInTier() {
        let roster = sampleRoster().roster
        #expect(roster.entries.indicesInTier == [0, 0, 1, 0, 1, 2])
    }
}
