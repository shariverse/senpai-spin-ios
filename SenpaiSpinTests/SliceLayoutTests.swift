import Foundation
@testable import SenpaiSpin
import Testing

struct SliceLayoutTests {
    @Test("角度の幅は重みの割合そのもの") func sweepIsWeightShare() {
        let layout = SliceLayout(weights: [3, 2, 1])
        #expect(layout.count == 3)
        #expect(layout.boundaries == [0, 180, 300, 360])
        #expect(layout.sweep(at: 0) == 180)
        #expect(layout.probability(at: 2) == 60.0 / 360)
        #expect(layout.midAngle(at: 1) == 240)
    }

    @Test("細いスライスも広げない") func thinSliceIsNotWidened() {
        let layout = SliceLayout(weights: [1, 99])
        #expect(abs(layout.sweep(at: 0) - 3.6) < 1e-9)
    }

    @Test("重みの合計が0なら等分") func zeroTotalIsEqual() {
        let layout = SliceLayout(weights: [0, -1, .nan])
        #expect(layout.boundaries == [0, 120, 240, 360])
    }

    @Test("盤面の角度からスライスを引く_境目の上は後のスライス") func indexAtWheelAngle() {
        let layout = SliceLayout(weights: [3, 2, 1])
        #expect(layout.index(atWheelAngle: 0) == 0)
        #expect(layout.index(atWheelAngle: 179.999) == 0)
        #expect(layout.index(atWheelAngle: 180) == 1)
        #expect(layout.index(atWheelAngle: 359.999) == 2)
        #expect(layout.index(atWheelAngle: 360) == 0)
        #expect(layout.index(atWheelAngle: -1) == 2)
    }

    @Test("回転角から針の下のスライスを引く") func indexUnderPointer() {
        let layout = SliceLayout(weights: [3, 2, 1])
        // R = 0 で針の下は盤面の 0 度。R が増えると針の下の角度は減る
        #expect(layout.indexUnderPointer(rotation: 0) == 0)
        #expect(layout.indexUnderPointer(rotation: 30) == 2) // 盤面の 330 度
        #expect(layout.indexUnderPointer(rotation: 90) == 1) // 盤面の 270 度
        #expect(layout.indexUnderPointer(rotation: 200) == 0) // 盤面の 160 度
        #expect(layout.indexUnderPointer(rotation: -30) == 0) // 盤面の 30 度
    }

    @Test("境目を越える回転角は等分なら360割る件数の倍数") func crossingsForEqualSlices() {
        let layout = SliceLayout.equal(count: 4)
        #expect(layout.crossingRotations(from: 0, to: 360) == [90, 180, 270, 360])
        #expect(layout.crossingRotations(from: 0, to: -180) == [-90, -180])
        #expect(layout.crossingRotations(from: 90, to: 180) == [180])
    }

    @Test("境目を越える回転角は重みに応じた位置") func crossingsForWeightedSlices() {
        let layout = SliceLayout(weights: [3, 2, 1]) // 境目 0・180・300
        // 境目 b を越えるのは R ≡ −b (mod 360): 0・180・60
        #expect(layout.crossingRotations(from: 0, to: 360) == [60, 180, 360])
        #expect(layout.crossingRotations(from: 360, to: 0) == [180, 60, 0])
    }

    @Test("境目を越えるたびに針の下のスライスが変わる") func crossingsMatchPointerChanges() {
        var rng = SeededGenerator(seed: 3)
        for _ in 0..<200 {
            let weights = (0..<Int.random(in: 2...12, using: &rng)).map { _ in Double.random(in: 0.5...7, using: &rng) }
            let layout = SliceLayout(weights: weights)
            let from = Double.random(in: -1000...1000, using: &rng)
            let to = from + Double.random(in: -2000...2000, using: &rng)
            let crossings = layout.crossingRotations(from: from, to: to)
            // 境目を越えた数と、境目の前後で針の下が変わった回数が一致する
            var changes = 0
            let steps = 4000
            var previous = layout.indexUnderPointer(rotation: from)
            for step in 1...steps {
                let rotation = from + (to - from) * Double(step) / Double(steps)
                let current = layout.indexUnderPointer(rotation: rotation)
                if current != previous { changes += 1 }
                previous = current
            }
            #expect(abs(crossings.count - changes) <= 1, "細かく刻んでも見落とす境目は高々 1 つ")
            // 動く順に並ぶ
            #expect(crossings == (to > from ? crossings.sorted() : crossings.sorted(by: >)))
        }
    }

    @Test("スライスが1つ以下なら境目は無い") func noCrossingsForSingleSlice() {
        #expect(SliceLayout(weights: [1]).crossingRotations(from: 0, to: 720).isEmpty)
        #expect(SliceLayout(weights: []).crossingRotations(from: 0, to: 720).isEmpty)
    }

    @Test("見た目の停止位置は境目から内側に寄せる") func visualStopIsInset() {
        let layout = SliceLayout(weights: [3, 2, 1]) // 境目 0・180・300
        #expect(layout.visualStopAngle(for: 180, index: 1) == 180 + SliceLayout.stopMargin)
        #expect(layout.visualStopAngle(for: 299.99, index: 1) == 300 - SliceLayout.stopMargin)
        #expect(layout.visualStopAngle(for: 240, index: 1) == 240)
        // 細いスライスでは幅の 1/4 までしか寄せない
        let thin = SliceLayout(weights: [1, 359])
        #expect(thin.visualStopAngle(for: 0, index: 0) == 0.25)
        #expect(thin.index(atWheelAngle: thin.visualStopAngle(for: 0.999, index: 0)) == 0)
    }

    @Test("広さが変わっても針は同じスライスの同じ割合の位置に残る", arguments: [0.0, 1, 3, -2])
    func rotationKeepsPointerInSlice(turns: Double) {
        let old = SliceLayout(weights: [3, 2, 2, 1, 1])
        let new = SliceLayout(weights: [1.5, 2, 2, 1, 1])
        for index in 0..<old.count {
            // スライスの中ほど（幅の 40% の位置）が針の下に来る回転角
            let angle = old.startAngle(at: index) + old.sweep(at: index) * 0.4
            let rotation = 360 - angle + 360 * turns
            #expect(old.indexUnderPointer(rotation: rotation) == index)
            let kept = old.rotationKeeping(index: index, at: rotation, in: new)
            #expect(new.indexUnderPointer(rotation: kept) == index)
            let newAngle = SliceLayout.wheelAngleUnderPointer(rotation: kept)
            let expected = new.startAngle(at: index) + new.sweep(at: index) * 0.4
            #expect(abs(newAngle - expected) < 1e-9)
            #expect(abs(kept - rotation) <= 180)
        }
    }

    @Test("新しい位置も境目から内側に寄せる") func rotationKeepsMargin() {
        let old = SliceLayout(weights: [1, 1])
        let new = SliceLayout(weights: [1, 3])
        // スライス 0 の端ぎりぎり（179.9 度）が針の下
        let rotation = 360 - 179.9
        let kept = old.rotationKeeping(index: 0, at: rotation, in: new)
        let angle = SliceLayout.wheelAngleUnderPointer(rotation: kept)
        #expect(angle <= new.endAngle(at: 0) - min(SliceLayout.stopMargin, new.sweep(at: 0) / 4) + 1e-9)
        #expect(new.indexUnderPointer(rotation: kept) == 0)
    }

    @Test("範囲外の添字なら回転角はそのまま") func rotationKeepingIgnoresBadIndex() {
        let layout = SliceLayout(weights: [1, 1])
        #expect(layout.rotationKeeping(index: 5, at: 42, in: layout) == 42)
    }
}
