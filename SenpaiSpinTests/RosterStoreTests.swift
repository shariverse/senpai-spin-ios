import Foundation
@testable import SenpaiSpin
import Testing

struct RosterStoreTests {
    private func makeStore() -> RosterStore {
        let name = "RosterStoreTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name) ?? .standard
        defaults.removePersistentDomain(forName: name)
        return RosterStore(defaults: defaults)
    }

    @Test("保存していなければnil") func emptyLoadsNil() {
        #expect(makeStore().load() == nil)
    }

    @Test("保存して読み戻すと同じ") func roundTrips() {
        let store = makeStore()
        var roster = Roster(template: .workplace, tierNames: ["部長", "課長", "一般", "新人"], task: "幹事")
        roster.renameMember(roster.members[0].id, to: "田中")
        roster.lastPicked = roster.members[1].id
        roster.excluded = [roster.members[2].id]
        store.save(roster)
        #expect(store.load() == roster)
    }

    @Test("読めないデータはnil") func brokenDataLoadsNil() {
        let store = makeStore()
        store.defaults.set(Data("{".utf8), forKey: Config.currentRosterKey)
        #expect(store.load() == nil)
    }

    @Test("立場の見つからない参加者と記録は落とす") func dropsOrphans() throws {
        let store = makeStore()
        let tier = Tier(name: "先輩")
        let kept = Member(tierID: tier.id)
        let orphan = Member(tierID: UUID())
        let roster = Roster(tiers: [tier], members: [kept, orphan], excluded: [orphan.id], lastPicked: orphan.id)
        store.save(roster)
        let loaded = try #require(store.load())
        #expect(loaded.members == [kept])
        #expect(loaded.excluded.isEmpty)
        #expect(loaded.lastPicked == nil)
    }

    @Test("立場が1つも無いデータはnil") func noTiersLoadsNil() {
        let store = makeStore()
        store.save(Roster(tiers: [], members: []))
        #expect(store.load() == nil)
    }
}
