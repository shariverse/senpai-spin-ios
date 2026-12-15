@testable import SenpaiSpin
import Testing

struct SpinMotionTests {
    private let layout = SliceLayout(weights: [3, 2, 2, 1, 1])

    @Test("始まる前は始点で長さを過ぎたら終点") func angleIsClamped() {
        let motion = SpinMotion(from: 10, to: 1_810, duration: 4.5, easing: Config.spinEasing)
        #expect(motion.angle(at: -1) == 10)
        #expect(motion.angle(at: 0) == 10)
        #expect(motion.angle(at: 4.5) == 1_810)
        #expect(motion.angle(at: 10) == 1_810)
        #expect(motion.angularVelocity(at: -1) == 0)
        #expect(motion.angularVelocity(at: 5) == 0)
        #expect(motion.fallback == 4.5 + Config.spinFallbackMargin)
    }

    @Test("境目を越える時刻は越える回転角の数だけあり昇順で長さの中") func crossingsMatchBoundaries() {
        let motion = SpinMotion(from: 0, to: 1_500, duration: 4.5, easing: Config.spinEasing)
        let times = motion.boundaryCrossings(layout: layout, minInterval: 0)
        #expect(times.count == layout.crossingRotations(from: 0, to: 1_500).count)
        #expect(times == times.sorted())
        #expect(times.allSatisfy { $0 > 0 && $0 <= 4.5 })
        // 各時刻の角度は、越える回転角に一致する
        for (time, rotation) in zip(times, layout.crossingRotations(from: 0, to: 1_500)) {
            #expect(abs(motion.angle(at: time) - rotation) < 1e-6)
        }
    }

    @Test("反時計回りでも同じ数だけ越える") func counterclockwiseCrossings() {
        let motion = SpinMotion(from: 0, to: -1_500, duration: 4.5, easing: Config.spinEasing)
        let times = motion.boundaryCrossings(layout: layout, minInterval: 0)
        #expect(times.count == layout.crossingRotations(from: 0, to: -1_500).count)
        #expect(times == times.sorted())
    }

    @Test("詰まった時刻は間引く") func thinsDenseCrossings() {
        let motion = SpinMotion(from: 0, to: 2_880, duration: 4.5, easing: Config.spinEasing)
        let all = motion.boundaryCrossings(layout: layout, minInterval: 0)
        let thinned = motion.boundaryCrossings(layout: layout, minInterval: 0.05)
        #expect(thinned.count < all.count)
        for (earlier, later) in zip(thinned, thinned.dropFirst()) {
            #expect(later - earlier >= 0.05)
        }
    }

    @Test("回らない動きは境目を越えない") func idleHasNoCrossings() {
        #expect(SpinMotion.idle.boundaryCrossings(layout: layout, minInterval: 0).isEmpty)
    }
}
