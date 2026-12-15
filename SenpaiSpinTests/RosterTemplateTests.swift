@testable import SenpaiSpin
import Testing

struct RosterTemplateTests {
    @Test("立場の数と人数の数がそろい段の上限に収まる", arguments: RosterTemplate.allCases)
    func shapesAreConsistent(template: RosterTemplate) {
        #expect(template.tierKeys.count == template.memberCounts.count)
        #expect((1...Config.maxTiers).contains(template.tierKeys.count))
        #expect(template.memberCounts.allSatisfy { $0 >= 1 })
        #expect(template.memberCounts.reduce(0, +) >= Config.minMembers)
    }

    @Test("テンプレートから作ると向きは上ほど・差はふつうでお題は残る", arguments: RosterTemplate.allCases)
    func makesRoster(template: RosterTemplate) {
        let names = L10n.tierNames(for: template)
        let roster = Roster(template: template, tierNames: names, task: "幹事")
        #expect(roster.tiers.map(\.name) == names)
        #expect(roster.members.count == template.memberCounts.reduce(0, +))
        #expect(roster.rule == WeightRule())
        #expect(roster.task == "幹事")
        #expect(roster.canSpin)
    }

    @Test("最初は先輩・後輩で先輩1・同期2・後輩2") func starterIsSenpaiKohai() {
        #expect(RosterTemplate.starter == .senpaiKohai)
        #expect(RosterTemplate.senpaiKohai.memberCounts == [1, 2, 2])
    }

    @Test("どのテンプレートも名前と立場の文言がある", arguments: RosterTemplate.allCases)
    func hasTitles(template: RosterTemplate) {
        #expect(!L10n.templateTitle(template).isEmpty)
        #expect(L10n.tierNames(for: template).allSatisfy { !$0.isEmpty })
    }
}
