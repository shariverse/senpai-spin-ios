@testable import SenpaiSpin
import SwiftUI
import Testing
import UIKit

/// テストの引数に渡すため、`@MainActor` の外に置く（このターゲットの既定の隔離は MainActor）。
nonisolated private let styles: [UIUserInterfaceStyle] = [.light, .dark]

/// 配色がライトとダークの両方で読めることを確かめる。
/// 比率は WCAG 2.1 の相対輝度とコントラスト比の定義に従う。本文相当は 4.5:1 を下限にする。
@MainActor
struct ThemeContrastTests {
    // MARK: 文字

    @Test("本文と補助の文字は地と面に対して4.5対1以上", arguments: styles)
    func textOnBackgrounds(style: UIUserInterfaceStyle) {
        for background in [Theme.paper, Theme.card] {
            #expect(ratio(Theme.ink, on: background, style) >= 4.5)
            #expect(ratio(Theme.subInk, on: background, style) >= 4.5)
            #expect(ratio(Theme.shuText, on: background, style) >= 4.5)
        }
    }

    // MARK: 塗りの上の文字

    @Test("立場の色の上のラベルは4.5対1以上", arguments: styles)
    func labelsOnTierColors(style: UIUserInterfaceStyle) {
        for tier in Theme.tierColors {
            #expect(ratio(Theme.onTier, on: tier, style) >= 4.5)
        }
    }

    @Test("立場の明るい色の上のラベルも4.5対1以上", arguments: styles)
    func labelsOnTierTints(style: UIUserInterfaceStyle) {
        for tint in Theme.tierTints {
            #expect(ratio(Theme.onTier, on: tint, style) >= 4.5)
        }
    }

    @Test("朱色の塗りの上の文字は4.5対1以上", arguments: styles)
    func textOnShu(style: UIUserInterfaceStyle) {
        #expect(ratio(Theme.onShu, on: Theme.shu, style) >= 4.5)
    }

    // MARK: 立場の色

    @Test("立場の色は段の上限と同じ6色で互いに違う") func tierColorsAreDistinct() {
        #expect(Theme.tierColors.count == Config.maxTiers)
        #expect(Set(Theme.tierPaints).count == Theme.tierPaints.count)
    }

    @Test("段が色の数より多いときは頭から繰り返す") func tierColorWraps() {
        let count = Theme.tierColors.count
        #expect(resolve(Theme.tierColor(rank: 0), .light) == resolve(Theme.tierColors[0], .light))
        #expect(resolve(Theme.tierColor(rank: count), .light) == resolve(Theme.tierColors[0], .light))
        #expect(resolve(Theme.tierColor(rank: count + 2), .light) == resolve(Theme.tierColors[2], .light))
        #expect(resolve(Theme.tierColor(rank: -1), .light) == resolve(Theme.tierColors[count - 1], .light))
    }

    @Test("同じ立場のスライスは1つおきに明るい色にする") func slicesAlternateWithinTier() {
        for rank in 0..<Theme.tierColors.count {
            let base = resolve(Theme.tierColor(rank: rank), .light)
            let tint = resolve(Theme.tierTint(rank: rank), .light)
            #expect(base != tint)
            #expect(luminance(tint) > luminance(base))
            #expect(resolve(Theme.sliceColor(rank: rank, indexInTier: 0), .light) == base)
            #expect(resolve(Theme.sliceColor(rank: rank, indexInTier: 1), .light) == tint)
            #expect(resolve(Theme.sliceColor(rank: rank, indexInTier: 2), .light) == base)
        }
    }

    @Test("色の値を混ぜる") func mixesHexColors() {
        #expect(Theme.mix(0x000000, with: 0xFFFFFF, amount: 0) == 0x000000)
        #expect(Theme.mix(0x000000, with: 0xFFFFFF, amount: 1) == 0xFFFFFF)
        #expect(Theme.mix(0x000000, with: 0xFFFFFF, amount: 0.5) == 0x808080)
        #expect(Theme.mix(0xFF0000, with: 0x0000FF, amount: 0.5) == 0x800080)
    }

    // MARK: 外観

    @Test("盤面・立場の色・朱色の塗りは外観で変わらない") func fixedColorsIgnoreAppearance() {
        let fixed = [Theme.shu, Theme.onShu, Theme.onTier, Theme.wheelRim, Theme.wheelSeparator, Theme.stopOutline]
            + Theme.tierColors + Theme.tierTints
        for color in fixed {
            #expect(resolve(color, .light) == resolve(color, .dark))
        }
    }

    @Test("地と本文は外観で入れ替わる") func backgroundAndTextSwap() {
        #expect(luminance(resolve(Theme.paper, .light)) > luminance(resolve(Theme.paper, .dark)))
        #expect(luminance(resolve(Theme.ink, .light)) < luminance(resolve(Theme.ink, .dark)))
    }

    // MARK: 計算

    private func resolve(_ color: Color, _ style: UIUserInterfaceStyle) -> UIColor {
        UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
    }

    private func ratio(_ foreground: Color, on background: Color, _ style: UIUserInterfaceStyle) -> Double {
        let front = luminance(resolve(foreground, style))
        let back = luminance(resolve(background, style))
        let high = max(front, back)
        let low = min(front, back)
        return (high + 0.05) / (low + 0.05)
    }

    private func luminance(_ color: UIColor) -> Double {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        func channel(_ value: CGFloat) -> Double {
            let linear = Double(value)
            return linear <= 0.04045 ? linear / 12.92 : pow((linear + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(red) + 0.7152 * channel(green) + 0.0722 * channel(blue)
    }
}

extension UIUserInterfaceStyle: @retroactive CustomTestStringConvertible {
    nonisolated public var testDescription: String {
        self == .dark ? "ダーク" : "ライト"
    }
}
