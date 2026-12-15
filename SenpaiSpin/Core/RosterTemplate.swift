import Foundation

/// 組み込みのテンプレート（SPEC §7.1）。立場（上から）と、選んだときの人数を決める。
/// 立場の名前は表示の言語に合わせて `L10n.tierNames(for:)` が `tierKeys` から引く。
/// 向きはどれも「上ほど当たりやすい」・差のつけ方は「ふつう」。下ほど当たりやすい向きのテンプレート、
/// 性別・国籍・宗教などの属性のテンプレートは作らない。
enum RosterTemplate: String, CaseIterable, Identifiable, Sendable {
    case senpaiKohai
    case workplace
    case school
    case ageGroup
    case family
    case everyone

    var id: String { rawValue }

    /// 最初の起動で選んでいるテンプレート。
    static let starter = RosterTemplate.senpaiKohai

    /// 立場の名前の文言の鍵（上から）。
    var tierKeys: [String] {
        switch self {
        case .senpaiKohai: ["tierSenpai", "tierPeer", "tierKohai"]
        case .workplace: ["tierManager", "tierLead", "tierStaff", "tierNewHire"]
        case .school: ["tierGrade3", "tierGrade2", "tierGrade1"]
        case .ageGroup: ["tierAge50", "tierAge40", "tierAge30", "tierAge20"]
        case .family: ["tierParent", "tierKid"]
        case .everyone: ["tierMember"]
        }
    }

    /// 選んだときの人数（上の段から。名前は空）。
    var memberCounts: [Int] {
        switch self {
        case .senpaiKohai: [1, 2, 2]
        case .workplace: [1, 1, 2, 1]
        case .school: [1, 2, 2]
        case .ageGroup: [1, 1, 1, 1]
        case .family: [2, 2]
        case .everyone: [4]
        }
    }
}

extension Roster {
    /// テンプレート `template` の立場と人数で作る。立場の名前 `tierNames` は呼ぶ側が言語に合わせて渡す（`L10n.tierNames(for:)`）。
    /// 向き・差のつけ方は既定（上ほど・ふつう）、お題は `task`（テンプレートを選び直してもお題は残す）。
    init(template: RosterTemplate, tierNames: [String], task: String = "") {
        let tiers = tierNames.map { Tier(name: $0) }
        let members = zip(tiers, template.memberCounts).flatMap { tier, count in
            (0..<max(count, 0)).map { _ in Member(tierID: tier.id) }
        }
        self.init(tiers: tiers, members: members, task: task)
    }
}
