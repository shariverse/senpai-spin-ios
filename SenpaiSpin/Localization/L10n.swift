import Foundation

/// 文言の入口。実体は `Localizable.xcstrings`（英語・日本語）で、鍵で引く。
/// 表示言語は OS の設定に従う（設定アプリのアプリ別言語も有効）。アプリ内での切り替えは持たない。
/// 鍵を足したら `Localizable.xcstrings` に両方の言語の値を足し、`keys` にも足す（`L10nTests` が確かめる）。
enum L10n {
    static var appName: String { tr("appName") }
    static var tagline: String { tr("tagline") }
    static var spin: String { tr("spin") }
    static var spinning: String { tr("spinning") }
    static var resultDecided: String { tr("resultDecided") }
    static func resultAnnouncement(_ label: String) -> String { fmt("resultAnnouncement", label) }
    static var needMoreMembers: String { tr("needMoreMembers") }
    static func wheelAccessibilityLabel(_ count: Int) -> String { fmt("wheelAccessibilityLabel", count) }

    // MARK: 編集

    static func memberCount(_ count: Int) -> String { plural("memberCount", count) }
    static func addMember(_ tierName: String) -> String { fmt("addMember", tierName) }
    static var membersLimit: String { fmt("membersLimit", Config.maxMembers) }
    static var editTiers: String { tr("editTiers") }
    static var chooseTemplate: String { tr("chooseTemplate") }
    static func templateConfirmTitle(_ template: RosterTemplate) -> String { fmt("templateConfirmTitle", templateTitle(template)) }
    static var templateConfirmMessage: String { tr("templateConfirmMessage") }
    static var replace: String { tr("replace") }
    static var cancel: String { tr("cancel") }
    static var done: String { tr("done") }
    static var delete: String { tr("delete") }
    static var addTier: String { tr("addTier") }
    static func newTierName(_ number: Int) -> String { fmt("newTierName", number) }
    static var tiersLimit: String { fmt("tiersLimit", Config.maxTiers) }
    static var tierEditorFooter: String { tr("tierEditorFooter") }
    static func deleteTierTitle(_ tierName: String) -> String { fmt("deleteTierTitle", tierName) }
    static var deleteTierMessage: String { tr("deleteTierMessage") }
    static var tierNamePlaceholder: String { tr("tierNamePlaceholder") }
    static func chanceAccessibility(_ percent: String) -> String { fmt("chanceAccessibility", percent) }

    // MARK: テンプレート

    static func templateTitle(_ template: RosterTemplate) -> String {
        tr("template" + template.rawValue.prefix(1).uppercased() + template.rawValue.dropFirst())
    }

    /// テンプレートの立場の名前（上から）。
    static func tierNames(for template: RosterTemplate) -> [String] {
        template.tierKeys.map(tr)
    }

    /// 鍵の一覧（`L10nTests` が両方の言語に値があることを確かめる）。テンプレートの鍵は `RosterTemplate` から足す。
    static let keys: [String] = [
        "appName", "tagline", "spin", "spinning", "resultDecided", "resultAnnouncement", "needMoreMembers",
        "wheelAccessibilityLabel", "memberCount", "addMember", "membersLimit", "editTiers", "chooseTemplate",
        "templateConfirmTitle", "templateConfirmMessage", "replace", "cancel", "done", "delete", "addTier", "newTierName",
        "tiersLimit", "tierEditorFooter", "deleteTierTitle", "deleteTierMessage", "tierNamePlaceholder", "chanceAccessibility"
    ] + RosterTemplate.allCases.flatMap(\.tierKeys)
        + RosterTemplate.allCases.map { "template" + $0.rawValue.prefix(1).uppercased() + $0.rawValue.dropFirst() }

    private static func tr(_ key: String) -> String {
        String(localized: String.LocalizationValue(key))
    }

    private static func fmt(_ key: String, _ args: CVarArg...) -> String {
        String(format: tr(key), locale: .current, arguments: args)
    }

    /// 複数形（`variations.plural`）を持つ文言。件数に応じた形を選ぶ。
    private static func plural(_ key: String, _ count: Int) -> String {
        String.localizedStringWithFormat(NSLocalizedString(key, comment: ""), count)
    }
}
