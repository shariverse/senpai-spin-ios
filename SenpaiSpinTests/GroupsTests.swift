import Foundation
@testable import SenpaiSpin
import Testing

@MainActor
struct GroupsTests {
    private func makeRoster() -> Roster {
        Roster(template: .senpaiKohai, tierNames: ["先輩", "同期", "後輩"], task: "幹事")
    }

    private func makeStore() throws -> GroupStore {
        let name = "GroupsTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return GroupStore(defaults: defaults)
    }

    @Test("保存するグループは外した人を持たず名前は20文字まで") func snapshotDropsExcluded() {
        var roster = makeRoster()
        roster.exclude(roster.members[0].id)
        let group = SavedGroup(name: "  " + String(repeating: "部", count: 30), roster: roster)
        #expect(group.roster.excluded.isEmpty)
        #expect(group.name.count == Config.maxNameLength)
        #expect(group.roster.task == "幹事")
    }

    @Test("無料は3つまででProは上限なし") func limit() {
        #expect(GroupLimit.canSaveMore(count: 2, isPro: false))
        #expect(!GroupLimit.canSaveMore(count: 3, isPro: false))
        #expect(GroupLimit.canSaveMore(count: 100, isPro: true))
    }

    @Test("保存して読み戻すと同じで読めないデータは空") func storeRoundTrips() throws {
        let store = try makeStore()
        #expect(store.load().isEmpty)
        let groups = [SavedGroup(name: "営業部", roster: makeRoster())]
        store.save(groups)
        #expect(store.load() == groups)
        store.defaults.set(Data("[".utf8), forKey: Config.savedGroupsKey)
        #expect(store.load().isEmpty)
    }

    @Test("上限までしか保存せず名前が空なら保存しない") func modelRespectsLimit() throws {
        let store = try makeStore()
        let model = GroupsModel(store: store)
        model.save(name: " ", roster: makeRoster())
        #expect(model.groups.isEmpty)
        for index in 1...4 {
            model.save(name: "グループ\(index)", roster: makeRoster())
        }
        #expect(model.groups.count == Config.freeGroupLimit)
        #expect(!model.canSaveMore)
        model.isPro = true
        model.save(name: "グループ4", roster: makeRoster())
        #expect(model.groups.count == Config.freeGroupLimit + 1)
        #expect(store.load() == model.groups)
    }

    @Test("名前の変更・上書き・削除") func renameOverwriteDelete() throws {
        let model = GroupsModel(store: try makeStore())
        model.save(name: "営業部", roster: makeRoster())
        let id = try #require(model.groups.first?.id)

        model.rename(id, to: "  ")
        #expect(model.groups.first?.name == "営業部")
        model.rename(id, to: "開発部")
        #expect(model.groups.first?.name == "開発部")

        let family = Roster(template: .family, tierNames: ["親", "子ども"])
        model.overwrite(id, with: family)
        #expect(model.groups.first?.roster.tiers.map(\.name) == ["親", "子ども"])
        #expect(model.groups.first?.name == "開発部")
        #expect(model.groups.first?.id == id)

        model.delete(id)
        #expect(model.groups.isEmpty)
    }

    @Test("読み込むと今の状態を置き換え結果と決まったことを消す") func loadReplacesRoster() throws {
        let model = HomeModel(roster: makeRoster())
        model.randomSource = AnyRandomNumberGenerator(SeededGenerator(seed: 5))
        model.rotation = try #require(model.beginSpin(reducedMotion: false))
        model.finishSpin()
        #expect(model.outcome != nil)

        var saved = Roster(template: .workplace, tierNames: ["部長", "課長", "一般", "新人"], task: "会計")
        saved.exclude(saved.members[0].id)
        model.load(SavedGroup(name: "職場", roster: saved))
        #expect(model.roster.tiers.map(\.name) == ["部長", "課長", "一般", "新人"])
        #expect(model.roster.task == "会計")
        #expect(model.roster.excluded.isEmpty)
        #expect(model.outcome == nil)
        #expect(model.decisions.isEmpty)
    }
}
