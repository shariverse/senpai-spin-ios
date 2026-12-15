import Foundation
@testable import SenpaiSpin
import Testing

struct RosterEditingTests {
    private func makeRoster() -> Roster {
        Roster(template: .senpaiKohai, tierNames: ["先輩", "同期", "後輩"])
    }

    @Test("立場に参加者を足すと追加した順で末尾に入る") func addsMember() throws {
        var roster = makeRoster()
        let kohai = roster.tiers[2].id
        let added = roster.addMember(to: kohai, name: "佐藤")
        let id = try #require(added)
        #expect(roster.members(in: kohai).last?.id == id)
        #expect(roster.members(in: kohai).last?.name == "佐藤")
        #expect(roster.entries.last?.label == "佐藤")
    }

    @Test("参加者は全体で24人まで") func capsMembers() {
        var roster = makeRoster()
        let tier = roster.tiers[0].id
        while roster.canAddMember {
            roster.addMember(to: tier)
        }
        #expect(roster.members.count == Config.maxMembers)
        #expect(roster.addMember(to: tier) == nil)
        #expect(roster.members.count == Config.maxMembers)
    }

    @Test("無い立場には足さない") func ignoresUnknownTier() {
        var roster = makeRoster()
        #expect(roster.addMember(to: UUID()) == nil)
        #expect(roster.members.count == 5)
    }

    @Test("参加者を消すと外した人と前回の人の記録からも消える") func removesMemberEverywhere() {
        var roster = makeRoster()
        let id = roster.members[0].id
        roster.excluded = [id]
        roster.lastPicked = id
        roster.removeMember(id)
        #expect(!roster.members.contains { $0.id == id })
        #expect(roster.excluded.isEmpty)
        #expect(roster.lastPicked == nil)
    }

    @Test("名前は20文字までに切る") func clipsNames() {
        var roster = makeRoster()
        let id = roster.members[0].id
        roster.renameMember(id, to: String(repeating: "あ", count: 25))
        #expect(roster.members[0].name.count == Config.maxNameLength)
        roster.renameMember(id, to: "")
        #expect(roster.members[0].name.isEmpty)
        #expect(roster.entries[0].label == "先輩 1")
    }

    @Test("立場はいちばん下に足し6段まで") func addsTiers() throws {
        var roster = makeRoster()
        let added = roster.addTier(named: "新人")
        let id = try #require(added)
        #expect(roster.tiers.last?.id == id)
        #expect(roster.addTier(named: "5") != nil)
        #expect(roster.addTier(named: "6") != nil)
        #expect(!roster.canAddTier)
        #expect(roster.addTier(named: "7") == nil)
        #expect(roster.tiers.count == Config.maxTiers)
    }

    @Test("立場を消すとその立場の参加者も消え最後の1段は消さない") func removesTiers() {
        var roster = makeRoster()
        let peer = roster.tiers[1].id
        roster.removeTier(peer)
        #expect(roster.tiers.map(\.name) == ["先輩", "後輩"])
        #expect(roster.members.count == 3)
        roster.removeTier(roster.tiers[0].id)
        #expect(!roster.canRemoveTier)
        roster.removeTier(roster.tiers[0].id)
        #expect(roster.tiers.count == 1)
    }

    @Test("立場の名前は空にしない") func keepsTierNameNonEmpty() {
        var roster = makeRoster()
        let id = roster.tiers[0].id
        roster.renameTier(id, to: "  ")
        #expect(roster.tiers[0].name == "先輩")
        roster.renameTier(id, to: " 部長 ")
        #expect(roster.tiers[0].name == "部長")
    }

    @Test(
        "立場の並べ替えはListのonMoveと同じ結果になる",
        arguments: [
            (IndexSet([0]), 3, ["同期", "後輩", "先輩"]),
            (IndexSet([2]), 0, ["後輩", "先輩", "同期"]),
            (IndexSet([0]), 2, ["同期", "先輩", "後輩"]),
            (IndexSet([1]), 1, ["先輩", "同期", "後輩"]),
            (IndexSet([0, 2]), 1, ["先輩", "後輩", "同期"])
        ]
    )
    func movesTiers(source: IndexSet, destination: Int, expected: [String]) {
        var roster = makeRoster()
        roster.moveTiers(fromOffsets: source, toOffset: destination)
        #expect(roster.tiers.map(\.name) == expected)
        var array = ["先輩", "同期", "後輩"]
        array.moveLikeList(fromOffsets: source, toOffset: destination)
        #expect(array == expected)
    }

    @Test("並べ替えると序列が変わり重みも入れ替わる") func reorderChangesWeights() {
        var roster = makeRoster()
        roster.moveTiers(fromOffsets: IndexSet([2]), toOffset: 0)
        #expect(roster.entries.map(\.weight) == [3, 3, 2, 1, 1])
        #expect(roster.entries.first?.label == "後輩 1")
    }

    @Test("外した人は盤面に出ず戻すとまた出る") func excludesAndRestores() {
        var roster = makeRoster()
        let id = roster.members[0].id
        roster.exclude(id)
        #expect(!roster.entries.contains { $0.memberID == id })
        roster.restore(id)
        #expect(roster.entries.contains { $0.memberID == id })
        roster.exclude(roster.members[1].id)
        roster.exclude(roster.members[2].id)
        roster.restoreAll()
        #expect(roster.excluded.isEmpty)
    }

    @Test("いない人は外さない") func ignoresUnknownExclusion() {
        var roster = makeRoster()
        roster.exclude(UUID())
        #expect(roster.excluded.isEmpty)
    }
}

private extension Array {
    /// `List` の `onMove` の並べ替え（SwiftUI の `move(fromOffsets:toOffset:)` と同じ）を、比べるために手で書いたもの。
    mutating func moveLikeList(fromOffsets source: IndexSet, toOffset destination: Int) {
        let moving = source.map { self[$0] }
        let before = source.count { $0 < destination }
        for index in source.sorted(by: >) {
            remove(at: index)
        }
        insert(contentsOf: moving, at: destination - before)
    }
}
