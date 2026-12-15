import Foundation
@testable import SenpaiSpin
import Testing

struct WheelLabelTests {
    private let diameter = WheelLabel.referenceDiameter
    private var radius: Double { diameter / 2 - 14 }

    @Test("広いスライスは上限の大きさで置く") func wideSliceUsesBaseSize() throws {
        let placement = try #require(WheelLabel.placement(sweep: 72, radius: radius, diameter: diameter))
        #expect(placement.fontSize == WheelLabel.baseFontSize)
        #expect(placement.innerRadius == radius * WheelLabel.innerFraction)
        #expect(placement.outerRadius == radius * WheelLabel.outerFraction)
    }

    @Test("細いスライスは小さくして外側に寄せる") func narrowSliceShrinksOutward() throws {
        let wide = try #require(WheelLabel.placement(sweep: 72, radius: radius, diameter: diameter))
        let narrow = try #require(WheelLabel.placement(sweep: 6, radius: radius, diameter: diameter))
        #expect(narrow.fontSize < wide.fontSize)
        #expect(narrow.innerRadius > wide.innerRadius)
        #expect(narrow.length >= narrow.fontSize * WheelLabel.minLengthInFonts)
    }

    @Test("文字の高さは置く範囲の内側の端でスライスの横幅に収まる", arguments: [3.0, 5, 8, 15, 30, 60, 120, 200])
    func heightFitsInsideSlice(sweep: Double) {
        guard let placement = WheelLabel.placement(sweep: sweep, radius: radius, diameter: diameter) else { return }
        let width = 2 * placement.innerRadius * sin(min(sweep, 180) / 2 * .pi / 180)
        #expect(placement.fontSize <= width * WheelLabel.heightFill + 1e-9)
        #expect(placement.fontSize >= WheelLabel.minFontSize)
    }

    @Test("文字が入らないほど細いスライスは省く") func tooNarrowIsHidden() {
        #expect(WheelLabel.placement(sweep: 2.5, radius: radius, diameter: diameter) == nil)
        #expect(WheelLabel.placement(sweep: 0, radius: radius, diameter: diameter) == nil)
        #expect(WheelLabel.placement(sweep: 360, radius: radius, diameter: diameter) == nil)
    }

    @Test("盤面が大きいほど文字も大きい") func scalesWithDiameter() throws {
        let small = try #require(WheelLabel.placement(sweep: 72, radius: 100, diameter: 228))
        let large = try #require(WheelLabel.placement(sweep: 72, radius: 166, diameter: 360))
        #expect(large.fontSize > small.fontSize)
    }

    @Test("左半分のラベルは逆さまにならないよう返す") func rotationKeepsTextUpright() {
        #expect(WheelLabel.rotation(midAngle: 90) == 0)
        #expect(WheelLabel.rotation(midAngle: 270) == 360)
        #expect(WheelLabel.rotation(midAngle: 45) == -45)
        #expect(WheelLabel.rotation(midAngle: 225) == 315)
    }
}
