import Foundation
@testable import SenpaiSpin
import Testing

struct WeightRuleTests {
    @Test("上ほど当たりやすいとき上の立場から段差ずつ重い") func seniorsMoreAddsStepFromTop() {
        let rule = WeightRule(direction: .seniorsMore, strength: .normal)
        #expect((0..<3).map { rule.tierWeight(rank: $0, tierCount: 3) } == [3, 2, 1])
    }

    @Test("下ほど当たりやすいとき下の立場から段差ずつ重い") func juniorsMoreAddsStepFromBottom() {
        let rule = WeightRule(direction: .juniorsMore, strength: .normal)
        #expect((0..<3).map { rule.tierWeight(rank: $0, tierCount: 3) } == [1, 2, 3])
    }

    @Test("みんな同じなら全員1") func evenIsAllOne() {
        let rule = WeightRule(direction: .even, strength: .strong)
        #expect((0..<4).map { rule.tierWeight(rank: $0, tierCount: 4) } == [1, 1, 1, 1])
    }

    @Test(
        "差のつけ方で段差が変わる",
        arguments: [(WeightStrength.gentle, [2.5, 2, 1.5, 1]), (.normal, [4, 3, 2, 1]), (.strong, [7, 5, 3, 1])]
    )
    func strengthChangesStep(strength: WeightStrength, expected: [Double]) {
        let rule = WeightRule(direction: .seniorsMore, strength: strength)
        #expect((0..<4).map { rule.tierWeight(rank: $0, tierCount: 4) } == expected)
    }

    @Test("段が1つなら向きによらず1") func singleTierIsOne() {
        for direction in WeightDirection.allCases {
            let rule = WeightRule(direction: direction, strength: .strong)
            #expect(rule.tierWeight(rank: 0, tierCount: 1) == 1)
        }
    }

    @Test("範囲外の番号は1") func outOfRangeRankIsOne() {
        let rule = WeightRule()
        #expect(rule.tierWeight(rank: -1, tierCount: 3) == 1)
        #expect(rule.tierWeight(rank: 3, tierCount: 3) == 1)
    }

    @Test("既定は上ほど当たりやすい_ふつう_前回の補正なし") func defaultRule() {
        let rule = WeightRule()
        #expect(rule.direction == .seniorsMore)
        #expect(rule.strength == .normal)
        #expect(!rule.lightenLastPicked)
    }
}
