import Foundation

/// 当たりやすさの向き（SPEC §3）。
enum WeightDirection: String, CaseIterable, Codable, Sendable {
    /// 上の立場ほど当たりやすい（既定）。
    case seniorsMore
    /// 下の立場ほど当たりやすい。テンプレートの既定にはしない（SPEC §7.1）。
    case juniorsMore
    /// みんな同じ。
    case even
}

/// 差のつけ方（SPEC §3）。1 段ごとに足す重み（段差）で、数値は画面に出さない。
enum WeightStrength: String, CaseIterable, Codable, Sendable {
    case gentle
    case normal
    case strong

    /// 1 段ごとに足す重み。
    var step: Double {
        switch self {
        case .gentle: 0.5
        case .normal: 1
        case .strong: 2
        }
    }
}

/// 重みの決め方。向き・差のつけ方・前回の人を当たりにくくするか。
struct WeightRule: Hashable, Codable, Sendable {
    var direction: WeightDirection
    var strength: WeightStrength
    /// 前回当たった人の重みを `lastPickedFactor` 倍にする。
    var lightenLastPicked: Bool

    /// 前回当たった人の重みに掛ける値。
    static let lastPickedFactor = 0.5

    init(direction: WeightDirection = .seniorsMore, strength: WeightStrength = .normal, lightenLastPicked: Bool = false) {
        self.direction = direction
        self.strength = strength
        self.lightenLastPicked = lightenLastPicked
    }

    /// 立場の重み。段の数 `tierCount`、上からの番号 `rank`（0 始まり）。
    /// 上ほど: 1 + 段差 × (段の数 − 1 − 番号)、下ほど: 1 + 段差 × 番号、みんな同じ: 1（段が 1 つでも 1）。
    /// 等比にしないのは、段が多いと最上段の重みが極端になるため（SPEC §3）。
    func tierWeight(rank: Int, tierCount: Int) -> Double {
        guard tierCount > 1, (0..<tierCount).contains(rank) else { return 1 }
        switch direction {
        case .seniorsMore: return 1 + strength.step * Double(tierCount - 1 - rank)
        case .juniorsMore: return 1 + strength.step * Double(rank)
        case .even: return 1
        }
    }
}
