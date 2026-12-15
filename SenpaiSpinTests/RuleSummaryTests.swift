@testable import SenpaiSpin
import Testing

struct RuleSummaryTests {
    private func makeRoster(rule: WeightRule = WeightRule()) -> Roster {
        var roster = Roster(template: .senpaiKohai, tierNames: ["先輩", "同期", "後輩"])
        roster.rule = rule
        return roster
    }

    @Test("内訳は立場ごとに1人あたりと合計の確率を出す") func sharesMatchWeights() {
        let shares = makeRoster().tierShares
        #expect(shares.map(\.name) == ["先輩", "同期", "後輩"])
        #expect(shares.map(\.headcount) == [1, 2, 2])
        let expectedPerPerson = [3.0 / 9, 2.0 / 9, 1.0 / 9]
        let expectedTotal = [3.0 / 9, 4.0 / 9, 2.0 / 9]
        for (share, expected) in zip(shares, expectedPerPerson) {
            #expect(abs(share.perPerson - expected) < 1e-12)
        }
        for (share, expected) in zip(shares, expectedTotal) {
            #expect(abs(share.total - expected) < 1e-12)
        }
        #expect(abs(shares.reduce(0) { $0 + $1.total } - 1) < 1e-12)
    }

    @Test("人のいない立場も1人あたりの確率を出し合計は0") func emptyTierShowsPerPerson() {
        var roster = makeRoster()
        roster.addTier(named: "新人")
        let last = roster.tierShares.last
        #expect(last?.headcount == 0)
        #expect(last?.total == 0)
        #expect((last?.perPerson ?? 0) > 0)
    }

    @Test("外した人は内訳の人数と確率に入れない") func excludedAreNotCounted() {
        var roster = makeRoster()
        roster.excluded = [roster.members[0].id]
        let shares = roster.tierShares
        #expect(shares[0].headcount == 0)
        #expect(shares[0].total == 0)
        #expect(abs(shares[1].total - 4.0 / 6) < 1e-12)
    }

    @Test("上ほどは最上段、下ほどは最下段の名前でルールを言う") func ruleKindNamesTheFavoredEnd() {
        #expect(makeRoster().ruleKind == .favors(tierName: "先輩", strength: .normal))
        let juniors = makeRoster(rule: WeightRule(direction: .juniorsMore, strength: .strong))
        #expect(juniors.ruleKind == .favors(tierName: "後輩", strength: .strong))
        #expect(makeRoster(rule: WeightRule(direction: .even)).ruleKind == .even)
    }

    @Test("立場が1段だけならみんな同じで差のつけ方は使わない") func singleTierIsEven() {
        let roster = Roster(template: .everyone, tierNames: ["メンバー"])
        #expect(roster.ruleKind == .even)
        #expect(!roster.usesStrength)
        #expect(makeRoster().usesStrength)
        #expect(!makeRoster(rule: WeightRule(direction: .even)).usesStrength)
    }

    @Test("お題は20文字まで") func clipsTask() {
        var roster = makeRoster()
        roster.setTask(String(repeating: "幹", count: 30))
        #expect(roster.task.count == Config.maxNameLength)
    }
}
