@testable import SenpaiSpin
import SwiftUI
import Testing
import UIKit

@MainActor
struct WheelThemeTests {
    @Test("どのテーマも立場の色と明るい色の上の文字が4.5対1以上", arguments: WheelTheme.allCases)
    func labelsAreReadable(theme: WheelTheme) {
        for rank in 0..<theme.paints.count {
            #expect(ratio(Theme.onTier, on: Theme.tierColor(rank: rank, theme: theme)) >= 4.5, "\(theme) \(rank)")
            #expect(ratio(Theme.onTier, on: Theme.tierTint(rank: rank, theme: theme)) >= 4.5, "\(theme) \(rank) の明るい色")
        }
    }

    @Test("どのテーマも段の上限と同じ6色で互いに違う", arguments: WheelTheme.allCases)
    func paintsAreDistinct(theme: WheelTheme) {
        #expect(theme.paints.count == Config.maxTiers)
        #expect(Set(theme.paints).count == theme.paints.count)
    }

    @Test("標準だけが無料で、標準の色は今の立場の色") func standardIsFree() {
        #expect(!WheelTheme.standard.isPro)
        #expect(WheelTheme.allCases.filter(\.isPro).count == WheelTheme.allCases.count - 1)
        #expect(WheelTheme.standard.paints == Theme.tierPaints)
    }

    @Test("保存値はリリース後に変えず、読めない値は標準") func storedValues() {
        #expect(WheelTheme.allCases.map(\.rawValue) == ["standard", "vivid", "sakura", "washi"])
        #expect(Config.wheelThemeKey == "wheelTheme")
        #expect(WheelTheme(storedValue: nil) == .standard)
        #expect(WheelTheme(storedValue: "rainbow") == .standard)
        #expect(WheelTheme(storedValue: "washi") == .washi)
    }

    @Test("テーマの名前がある", arguments: WheelTheme.allCases)
    func names(theme: WheelTheme) {
        #expect(!L10n.themeName(theme).isEmpty)
    }

    @Test("段が色の数より多いときは頭から繰り返す") func wraps() {
        #expect(Theme.paint(rank: 6, theme: .vivid) == WheelTheme.vivid.paints[0])
        #expect(Theme.paint(rank: -1, theme: .sakura) == WheelTheme.sakura.paints[5])
    }

    private func ratio(_ foreground: Color, on background: Color) -> Double {
        let front = luminance(UIColor(foreground))
        let back = luminance(UIColor(background))
        return (max(front, back) + 0.05) / (min(front, back) + 0.05)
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
