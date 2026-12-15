import Foundation
@testable import SenpaiSpin
import Testing

struct RouletteMathTests {
    private func randomLayout(using rng: inout SeededGenerator) -> SliceLayout {
        let count = Int.random(in: 2...Config.maxMembers, using: &rng)
        return SliceLayout(weights: (0..<count).map { _ in Double.random(in: 0.5...7, using: &rng) })
    }

    @Test("抽選したスライスが針の下で止まる") func drawnSliceStopsUnderPointer() {
        var rng = SeededGenerator(seed: 42)
        var current = 0.0
        for _ in 0..<2000 {
            let layout = randomLayout(using: &rng)
            let draw = RouletteMath.draw(current: current, layout: layout, using: &rng)
            #expect(layout.indexUnderPointer(rotation: draw.rotation) == draw.index)
            #expect(layout.index(atWheelAngle: draw.drawnAngle) == draw.index)
            #expect(draw.rotation > current)
            current = draw.rotation
        }
    }

    @Test("反時計回りでも抽選したスライスが針の下で止まり累積角が減る") func counterclockwiseDrawStopsUnderPointer() {
        var rng = SeededGenerator(seed: 8)
        var current = 0.0
        for _ in 0..<2000 {
            let layout = randomLayout(using: &rng)
            let draw = RouletteMath.draw(current: current, layout: layout, direction: .counterclockwise, using: &rng)
            #expect(layout.indexUnderPointer(rotation: draw.rotation) == draw.index)
            #expect(draw.rotation < current)
            current = draw.rotation
        }
    }

    @Test("最低でも4周と10度は回る") func spinsAtLeastFourTurns() {
        var rng = SeededGenerator(seed: 7)
        let layout = SliceLayout(weights: [3, 2, 1])
        for _ in 0..<500 {
            let draw = RouletteMath.draw(current: 123.4, layout: layout, using: &rng)
            #expect(draw.rotation - 123.4 >= 4 * 360 + 10)
            #expect(draw.rotation - 123.4 < 9 * 360 + 360)
        }
    }

    @Test("周回数を与えるとその周回数だけ回る") func givenFullSpinsAreUsed() {
        var rng = SeededGenerator(seed: 11)
        let layout = SliceLayout(weights: [1, 1, 5])
        for spins in 0...12 {
            let draw = RouletteMath.draw(current: 10, layout: layout, fullSpins: spins, using: &rng)
            #expect(draw.rotation - 10 >= Double(spins) * 360 + 10)
            #expect(draw.rotation - 10 < Double(spins) * 360 + 370)
        }
    }

    @Test("止まる頻度は盤面の広さの割合に合う") func frequenciesMatchSliceShares() {
        // 広さ 3:2:1 の盤面を 60,000 回抽選すると、頻度は 1/2・1/3・1/6 に近い
        var rng = SeededGenerator(seed: 2026)
        let layout = SliceLayout(weights: [3, 2, 1])
        var counts = [0, 0, 0]
        let trials = 60000
        var current = 0.0
        for _ in 0..<trials {
            let draw = RouletteMath.draw(current: current, layout: layout, using: &rng)
            counts[draw.index] += 1
            current = draw.rotation
        }
        for index in 0..<3 {
            let expected = layout.probability(at: index)
            let observed = Double(counts[index]) / Double(trials)
            // 標準誤差は高々 sqrt(0.25 / 60000) ≈ 0.002。5 倍の幅で確かめる
            #expect(abs(observed - expected) < 0.01, "スライス \(index): 期待 \(expected)、実際 \(observed)")
        }
    }

    @Test("見た目の停止位置は境目の線の上にならない") func visualStopIsNotOnBoundary() {
        let layout = SliceLayout(weights: [3, 2, 1])
        for boundary in [0.0, 180, 300] {
            for angle in [boundary, boundary + 0.01, boundary - 0.01] {
                let draw = RouletteMath.draw(current: 0, layout: layout, angle: angle, fullSpins: 4)
                let shown = SliceLayout.wheelAngleUnderPointer(rotation: draw.rotation)
                let distances = layout.boundaries.map { abs($0 - shown) }
                #expect(distances.min()! >= SliceLayout.stopMargin - 1e-9)
                #expect(layout.indexUnderPointer(rotation: draw.rotation) == draw.index)
            }
        }
    }
}
