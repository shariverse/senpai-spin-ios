@testable import SenpaiSpin
import Testing

struct CubicBezierCurveTests {
    private let curve = Config.spinEasing

    @Test("端点は0と1") func endpoints() {
        #expect(curve.progress(atTime: 0) == 0)
        #expect(curve.progress(atTime: 1) == 1)
        #expect(curve.time(atProgress: 0) == 0)
        #expect(curve.time(atProgress: 1) == 1)
    }

    @Test("時刻から進み具合と進み具合から時刻は逆関数") func inverse() {
        for step in 1..<20 {
            let time = Double(step) / 20
            #expect(abs(curve.time(atProgress: curve.progress(atTime: time)) - time) < 1e-9)
        }
    }

    @Test("進み具合は時刻に対して単調に増える") func monotonic() {
        var previous = 0.0
        for step in 1...100 {
            let progress = curve.progress(atTime: Double(step) / 100)
            #expect(progress >= previous)
            previous = progress
        }
    }

    @Test("止まる直前の傾きは0に近い") func slowsToStop() {
        #expect(curve.slope(atTime: 1) < 0.05)
        #expect(curve.slope(atTime: 0.05) > 2)
    }
}
