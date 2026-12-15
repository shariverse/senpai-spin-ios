@testable import SenpaiSpin
import Testing

@MainActor
struct HomeModelTests {
    private func makeModel(seed: UInt64 = 7) -> HomeModel {
        let model = HomeModel(roster: .starter(tierNames: ["先輩", "同期", "後輩"]))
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
}
