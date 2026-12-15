import CoreGraphics
import Foundation
@testable import SenpaiSpin
import Testing

struct FlickTests {
    private let center = CGPoint(x: 100, y: 100)

    @Test("指が中心のまわりを回った角度だけ回す") func rotationDelta() {
        let top = CGPoint(x: 100, y: 0)
        let right = CGPoint(x: 200, y: 100)
        #expect(abs(WheelDrag.rotationDelta(from: top, to: right, center: center) - 90) < 1e-9)
        #expect(abs(WheelDrag.rotationDelta(from: right, to: top, center: center) + 90) < 1e-9)
    }

    @Test("中心付近を通る動きは数えない") func deadZone() {
        let left = CGPoint(x: 0, y: 100)
        let right = CGPoint(x: 200, y: 100)
        #expect(WheelDrag.rotationDelta(from: left, to: right, center: center) == 0)
    }

    @Test("盤面の円の内側だけで触り始められる") func hitArea() {
        let side = 320.0
        let middle = CGPoint(x: 160, y: 160)
        #expect(WheelDrag.contains(CGPoint(x: 160, y: 30), center: middle, side: side))
        #expect(!WheelDrag.contains(CGPoint(x: 160, y: 5), center: middle, side: side))
        #expect(!WheelDrag.contains(CGPoint(x: 2, y: 2), center: middle, side: side))
    }

    @Test("越えた境目の数は不等間隔の境目で数える") func boundaryCrossings() {
        let layout = SliceLayout(weights: [3, 1])
        // 境目は 0 度と 270 度。回転角 R で針の下は 360 − R
        #expect(WheelDrag.boundaryCrossings(from: 0, to: 80, layout: layout) == 0)
        #expect(WheelDrag.boundaryCrossings(from: 0, to: 100, layout: layout) == 1)
        #expect(WheelDrag.boundaryCrossings(from: 100, to: 1, layout: layout) == 1)
        #expect(WheelDrag.boundaryCrossings(from: 0, to: 360, layout: layout) == 2)
    }

    @Test("詰まった境目の音と触覚は間引く") func throttle() {
        var throttle = WheelDrag.FeedbackThrottle()
        let first = throttle.cross(at: 0)
        #expect(first.click && first.haptic)
        let tooSoon = throttle.cross(at: 0.01)
        #expect(!tooSoon.click && !tooSoon.haptic)
        let clickOnly = throttle.cross(at: 0.04)
        #expect(clickOnly.click && !clickOnly.haptic)
        let both = throttle.cross(at: 0.08)
        #expect(both.click && both.haptic)
    }

    @Test("離す直前の窓の中で回った角度から角速度を出す") func angularVelocity() {
        let samples = [
            FlickSpin.Sample(time: 0.0, location: CGPoint(x: 100, y: 0)),
            FlickSpin.Sample(time: 0.05, location: CGPoint(x: 170.71, y: 29.29)),
            FlickSpin.Sample(time: 0.1, location: CGPoint(x: 200, y: 100))
        ]
        #expect(abs(FlickSpin.angularVelocity(samples: samples, center: center) - 900) < 1)
        #expect(FlickSpin.angularVelocity(samples: [], center: center) == 0)
    }

    @Test("角速度を周回数と向きに写す") func spin() {
        #expect(FlickSpin.spin(angularVelocity: 200) == nil)
        #expect(FlickSpin.spin(angularVelocity: 240)?.fullSpins == Config.fullSpinRange.lowerBound)
        #expect(FlickSpin.spin(angularVelocity: 5_000)?.fullSpins == Config.fullSpinRange.upperBound)
        #expect(FlickSpin.spin(angularVelocity: 500)?.direction == .clockwise)
        #expect(FlickSpin.spin(angularVelocity: -500)?.direction == .counterclockwise)
    }

    @Test("フリックの曲線は回り始めの傾きだけを変える") func easing() {
        let base = Config.spinEasing
        let curve = FlickSpin.easing(angularVelocity: 900, distance: 1_800, duration: 4.5)
        #expect(curve.x1 == base.x1)
        #expect(curve.x2 == base.x2)
        #expect(curve.y2 == base.y2)
        #expect(abs(curve.y1 - 900 * 4.5 / 1_800 * base.x1) < 1e-9)
    }

    @Test("勢いの足りないフリックは少しだけ惰性で回る") func coast() throws {
        let motion = try #require(FlickCoast.coast(from: 10, angularVelocity: 100))
        #expect(motion.to - motion.from == 25)
        #expect(abs(motion.duration - 0.5) < 1e-9)
        let back = try #require(FlickCoast.coast(from: 0, angularVelocity: -1_000))
        #expect(back.to == -Config.flickCoastMaxAngle)
        #expect(FlickCoast.coast(from: 0, angularVelocity: 5) == nil)
    }
}

@MainActor
struct DragModelTests {
    private func makeModel() -> HomeModel {
        let model = HomeModel(roster: Roster(template: .senpaiKohai, tierNames: ["先輩", "同期", "後輩"]))
        model.randomSource = AnyRandomNumberGenerator(SeededGenerator(seed: 9))
        return model
    }

    @Test("指で回すと回転角に足し、結果の強調だけ外す") func rotateDismissesHighlight() throws {
        let model = makeModel()
        model.rotation = try #require(model.beginSpin(reducedMotion: false))
        model.finishSpin()
        let stopped = model.rotation
        model.rotate(by: 30)
        #expect(model.rotation == stopped + 30)
        #expect(model.highlightDismissed)
        #expect(model.outcome != nil)
        #expect(model.resultRotation == stopped)
        _ = model.beginSpin(reducedMotion: false)
        #expect(!model.highlightDismissed)
    }

    @Test("惰性は抽選せず、途中で触れたらその角度で止める") func coastAndStop() throws {
        let model = makeModel()
        var clock = 100.0
        model.now = { clock }
        let target = try #require(model.beginCoast(angularVelocity: 200, reducedMotion: false))
        #expect(target == 50)
        #expect(!model.spinning)
        #expect(model.outcome == nil)
        model.rotation = target
        clock += model.motion.duration / 2
        let stopped = try #require(model.stopCoast())
        #expect(stopped > 0 && stopped < 50)
        #expect(model.rotation == stopped)
        #expect(model.stopCoast() == nil)
    }

    @Test("視差効果を減らす設定では惰性を付けない") func noCoastWithReducedMotion() {
        #expect(makeModel().beginCoast(angularVelocity: 200, reducedMotion: true) == nil)
    }

    @Test("フリックで始めても止まる位置は同じ乱数で決まり、回り始めの速さだけ指に合わせる") func flickKeepsDraw() throws {
        let plain = makeModel()
        let flick = makeModel()
        let plainNext = try #require(plain.beginSpin(reducedMotion: false, fullSpins: 6))
        let flickNext = try #require(flick.beginSpin(reducedMotion: false, fullSpins: 6, releaseVelocity: 1_500))
        #expect(plainNext == flickNext)
        let expected = FlickSpin.easing(angularVelocity: 1_500, distance: abs(flickNext), duration: Config.spinDuration)
        #expect(flick.motion.easing == expected)
        #expect(flick.motion.duration == plain.motion.duration)
    }

    @Test("指で動かしている間の境目は触覚を刻む") func dragBoundaryTicks() {
        let model = makeModel()
        #expect(model.crossDragBoundary(at: 1))
        #expect(model.dragBoundaryTick == 1)
        #expect(!model.crossDragBoundary(at: 1.01))
        #expect(model.dragBoundaryTick == 1)
    }
}
