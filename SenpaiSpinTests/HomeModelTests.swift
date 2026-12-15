import Foundation
@testable import SenpaiSpin
import Testing

@MainActor
struct HomeModelTests {
    private func makeModel(seed: UInt64 = 7) -> HomeModel {
        let model = HomeModel(roster: Roster(template: .senpaiKohai, tierNames: ["先輩", "同期", "後輩"]))
        model.randomSource = AnyRandomNumberGenerator(SeededGenerator(seed: seed))
        return model
    }

    @Test("止まる位置と結果は抽選と同じ乱数の列で決まる") func spinUsesDraw() throws {
        let model = makeModel()
        var rng = SeededGenerator(seed: 7)
        let expected = RouletteMath.draw(current: 0, layout: model.layout, using: &rng)

        let next = try #require(model.beginSpin(reducedMotion: false))
        #expect(next == expected.rotation)
        #expect(model.spinning)
        #expect(model.outcome == nil)
        #expect(model.motion.from == 0)
        #expect(model.motion.to == next)

        model.rotation = next
        model.finishSpin()
        let outcome = try #require(model.outcome)
        #expect(outcome.index == expected.index)
        #expect(outcome.memberID == model.entries[expected.index].memberID)
        #expect(model.layout.indexUnderPointer(rotation: model.rotation) == outcome.index)
        #expect(!model.spinning)
    }

    @Test("回っている間は次のスピンを始めない") func ignoresSpinWhileSpinning() {
        let model = makeModel()
        #expect(model.beginSpin(reducedMotion: false) != nil)
        #expect(!model.canSpin)
        #expect(model.beginSpin(reducedMotion: false) == nil)
        #expect(model.spinCount == 1)
    }

    @Test("次のスピンを始めたら前の結果を消す") func clearsPreviousOutcome() throws {
        let model = makeModel()
        model.rotation = try #require(model.beginSpin(reducedMotion: false))
        model.finishSpin()
        #expect(model.outcome != nil)
        _ = model.beginSpin(reducedMotion: false)
        #expect(model.outcome == nil)
        #expect(model.spinCount == 2)
    }

    @Test("完了を2回呼んでも結果は変わらない") func finishIsIdempotent() throws {
        let model = makeModel()
        model.rotation = try #require(model.beginSpin(reducedMotion: false))
        model.finishSpin()
        let first = model.outcome
        model.finishSpin()
        #expect(model.outcome == first)
    }

    @Test("視差効果を減らす設定では保険のタイマーで結果が出る") func reducedMotionFinishesByTimer() async throws {
        let model = makeModel()
        model.rotation = try #require(model.beginSpin(reducedMotion: true))
        #expect(model.outcome == nil)
        try await Task.sleep(for: .seconds(Config.reducedMotionSpinDuration + 0.5))
        #expect(model.outcome != nil)
        #expect(!model.spinning)
    }

    @Test("参加者が2人に満たないと回せない") func needsTwoMembers() {
        let tier = Tier(name: "先輩")
        let model = HomeModel(roster: Roster(tiers: [tier], members: [Member(tierID: tier.id)]))
        #expect(!model.canSpin)
        #expect(model.beginSpin(reducedMotion: false) == nil)
    }

    @Test("どの種でも結果は針の下のスライスに一致する", arguments: [1, 2, 3, 4, 5, 6, 7, 8] as [UInt64])
    func outcomeMatchesPointer(seed: UInt64) throws {
        let model = makeModel(seed: seed)
        for _ in 0..<5 {
            model.rotation = try #require(model.beginSpin(reducedMotion: false))
            model.finishSpin()
            let outcome = try #require(model.outcome)
            #expect(model.layout.indexUnderPointer(rotation: model.rotation) == outcome.index)
        }
    }

    @Test("編集すると保存し表示中の結果を消す") func editSavesAndClearsOutcome() throws {
        let name = "HomeModelTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        let store = RosterStore(defaults: defaults)
        let model = HomeModel(store: store)
        model.randomSource = AnyRandomNumberGenerator(SeededGenerator(seed: 1))
        model.rotation = try #require(model.beginSpin(reducedMotion: false))
        model.finishSpin()
        #expect(model.outcome != nil)

        model.addMember(to: model.roster.tiers[0].id)
        #expect(model.outcome == nil)
        #expect(store.load() == model.roster)
        #expect(model.roster.members.count == 6)
    }

    @Test("回っている間は編集しない") func noEditWhileSpinning() {
        let model = makeModel()
        _ = model.beginSpin(reducedMotion: false)
        let before = model.roster
        model.addMember(to: model.roster.tiers[0].id)
        model.removeMember(model.roster.members[0].id)
        model.apply(.everyone)
        #expect(model.roster == before)
        #expect(!model.canEdit)
    }

    @Test("テンプレートを選び直すとお題を残して置き換える") func applyTemplateKeepsTask() {
        var roster = Roster(template: .senpaiKohai, tierNames: ["先輩", "同期", "後輩"])
        roster.task = "幹事"
        let model = HomeModel(roster: roster)
        model.apply(.family)
        #expect(model.roster.tiers.count == 2)
        #expect(model.roster.members.count == 4)
        #expect(model.roster.task == "幹事")
    }

    @Test("同じ名前に変えても何もしない") func renameToSameNameIsNoop() throws {
        let model = makeModel()
        model.rotation = try #require(model.beginSpin(reducedMotion: false))
        model.finishSpin()
        model.renameMember(model.roster.members[0].id, to: "")
        #expect(model.outcome != nil)
    }

    @Test("お題を変えても表示中の結果は残す") func taskKeepsOutcome() throws {
        let model = makeModel()
        model.rotation = try #require(model.beginSpin(reducedMotion: false))
        model.finishSpin()
        model.setTask("幹事")
        #expect(model.roster.task == "幹事")
        #expect(model.outcome != nil)
    }

    @Test("向きと差のつけ方を変えると盤面が変わり結果を消す") func ruleChangeClearsOutcome() throws {
        let model = makeModel()
        model.rotation = try #require(model.beginSpin(reducedMotion: false))
        model.finishSpin()
        model.setDirection(.juniorsMore)
        #expect(model.outcome == nil)
        #expect(model.entries.map(\.weight) == [1, 2, 2, 3, 3])
        model.setStrength(.strong)
        #expect(model.entries.map(\.weight) == [1, 3, 3, 5, 5])
    }
}
