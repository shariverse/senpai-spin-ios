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

    // MARK: 当たりやすさ・お題

    /// ルールの 1 文（例:「先輩ほど当たりやすい・ふつう」「みんな同じ」）。
    static func ruleSentence(_ kind: RuleKind) -> String {
        switch kind {
        case .even: tr("ruleEven")
        case let .favors(tierName, strength): fmt("ruleJoin", fmt("ruleFavors", tierName), strengthName(strength))
        }
    }

    static func strengthName(_ strength: WeightStrength) -> String {
        switch strength {
        case .gentle: tr("strengthGentle")
        case .normal: tr("strengthNormal")
        case .strong: tr("strengthStrong")
        }
    }

    static func directionName(_ direction: WeightDirection) -> String {
        switch direction {
        case .seniorsMore: tr("directionSeniorsMore")
        case .juniorsMore: tr("directionJuniorsMore")
        case .even: tr("directionEven")
        }
    }

    static var directionLabel: String { tr("directionLabel") }
    static var strengthLabel: String { tr("strengthLabel") }
    static var chancesSectionTitle: String { tr("chancesSectionTitle") }
    static var taskSectionTitle: String { tr("taskSectionTitle") }
    static var taskPlaceholder: String { tr("taskPlaceholder") }
    /// お題の候補（SPEC §7.3）。
    static var taskSuggestions: [String] { taskSuggestionKeys.map(tr) }
    static func resultTaskHeading(_ task: String) -> String { fmt("resultTaskHeading", task) }
    static var breakdownTitle: String { tr("breakdownTitle") }
    static func breakdownPerPerson(_ percent: String) -> String { fmt("breakdownPerPerson", percent) }
    static func breakdownTotal(_ percent: String) -> String { fmt("breakdownTotal", percent) }
    static var breakdownFooter: String { tr("breakdownFooter") }
    static var breakdownHint: String { tr("breakdownHint") }

    private static let taskSuggestionKeys = [
        "taskOrganizer", "taskTreasurer", "taskCleanup", "taskShopping", "taskToast", "taskFirstPresenter"
    ]

    // MARK: 結果のあと・前回の人

    static var spinAgain: String { tr("spinAgain") }
    static var excludeAndNext: String { tr("excludeAndNext") }
    static var restoreAll: String { tr("restoreAll") }
    static var restore: String { tr("restore") }
    static var excludedBadge: String { tr("excludedBadge") }
    static var lastPickedBadge: String { tr("lastPickedBadge") }
    static var lightenLastPicked: String { tr("lightenLastPicked") }
    static var lightenLastPickedFooter: String { tr("lightenLastPickedFooter") }
    static var nextTaskTitle: String { tr("nextTaskTitle") }
    static func nextTaskMessage(_ label: String) -> String { fmt("nextTaskMessage", label) }
    static var excludeAndSpin: String { tr("excludeAndSpin") }
    static var decisionsTitle: String { tr("decisionsTitle") }
    static var decisionNoTask: String { tr("decisionNoTask") }
    static func breakdownLastPickedNote(_ label: String) -> String { fmt("breakdownLastPickedNote", label) }
    static var remainingOne: String { tr("remainingOne") }

    // MARK: 設定

    static var settings: String { tr("settings") }
    static var soundSection: String { tr("soundSection") }
    static var soundEffects: String { tr("soundEffects") }
    static var haptics: String { tr("haptics") }
    static var soundFooter: String { tr("soundFooter") }
    static var appearance: String { tr("appearance") }
    static var about: String { tr("about") }
    static var adPrivacySettings: String { tr("adPrivacySettings") }
    static var version: String { tr("version") }
    static var licenses: String { tr("licenses") }
    static var copyright: String { tr("copyright") }

    static func appearanceName(_ mode: AppearanceMode) -> String {
        switch mode {
        case .system: tr("appearanceSystem")
        case .light: tr("appearanceLight")
        case .dark: tr("appearanceDark")
        }
    }

    // MARK: グループ

    static var groups: String { tr("groups") }
    static var saveCurrentGroup: String { tr("saveCurrentGroup") }
    static var groupNameTitle: String { tr("groupNameTitle") }
    static var groupNamePlaceholder: String { tr("groupNamePlaceholder") }
    static var save: String { tr("save") }
    static func loadGroupTitle(_ name: String) -> String { fmt("loadGroupTitle", name) }
    static var loadGroupMessage: String { tr("loadGroupMessage") }
    static var load: String { tr("load") }
    static var overwriteGroup: String { tr("overwriteGroup") }
    static var renameGroup: String { tr("renameGroup") }
    static var groupsLimitFree: String { fmt("groupsLimitFree", Config.freeGroupLimit) }
    static var groupsEmpty: String { tr("groupsEmpty") }

    /// グループの行の説明（例:「先輩・同期・後輩・5人」）。
    static func groupSummary(_ roster: Roster) -> String {
        let separator = Locale.current.language.languageCode == .japanese ? "・" : ", "
        return fmt("groupSummary", roster.tiers.map(\.name).joined(separator: separator), memberCount(roster.members.count))
    }

    // MARK: 共有（SPEC §9）

    static var share: String { tr("share") }
    static var shareHashtag: String { tr("shareHashtag") }
    static func sharePerPerson(_ tierName: String, _ percent: String) -> String { fmt("sharePerPerson", tierName, percent) }

    static var shareVideo: String { tr("shareVideo") }
    static func shareVideoMaking(_ percent: String) -> String { fmt("shareVideoMaking", percent) }
    static var shareVideoFailed: String { tr("shareVideoFailed") }
    static var videoHeading: String { tr("videoHeading") }
    static func videoHeadingTask(_ task: String) -> String { fmt("videoHeadingTask", task) }
    /// 「田中 に決定！」（共有動画の結果の帯）。
    static func shareDecidedLine(_ label: String) -> String { fmt("shareDecided", label) }

    /// 共有の本文（SPEC §9.3）。「{お題}は {名前} に決定！」・ルールの 1 文・ハッシュタグ。App Store の URL は ID が決まったら足す。
    static func shareText(task: String, label: String, rule: RuleKind) -> String {
        let headline = task.isEmpty ? fmt("shareDecided", label) : fmt("shareDecidedWithTask", task, label)
        return [headline, ruleSentence(rule), "", shareHashtag].joined(separator: "\n")
    }

    // MARK: Pro（SPEC §10.1）

    static var proTitle: String { tr("proTitle") }
    static var proSubtitle: String { tr("proSubtitle") }
    static var proBenefitNoAds: String { tr("proBenefitNoAds") }
    static var proBenefitNoAdsDetail: String { tr("proBenefitNoAdsDetail") }
    static var proBenefitGroups: String { tr("proBenefitGroups") }
    static var proBenefitGroupsDetail: String { fmt("proBenefitGroupsDetail", Config.freeGroupLimit) }
    static var proBenefitThemes: String { tr("proBenefitThemes") }
    static var proBenefitThemesDetail: String { tr("proBenefitThemesDetail") }
    static var proFreeNote: String { tr("proFreeNote") }
    static func proBuy(_ price: String) -> String { fmt("proBuy", price) }
    static var proRestore: String { tr("proRestore") }
    static var proOwned: String { tr("proOwned") }
    static var proFailed: String { tr("proFailed") }
    static var proPending: String { tr("proPending") }
    static var proUnavailable: String { tr("proUnavailable") }
    static var proSeeMore: String { tr("proSeeMore") }

    // MARK: 結果の演出

    static var stamp: String { tr("stamp") }
    static var spinEffects: String { tr("spinEffects") }
    static var spinEffectsFooter: String { tr("spinEffectsFooter") }

    // MARK: 盤面のテーマ

    static var wheelThemeSection: String { tr("wheelThemeSection") }
    static var themeProNote: String { tr("themeProNote") }

    static func themeName(_ theme: WheelTheme) -> String {
        switch theme {
        case .standard: tr("themeStandard")
        case .vivid: tr("themeVivid")
        case .sakura: tr("themeSakura")
        case .washi: tr("themeWashi")
        }
    }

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
        "tiersLimit", "tierEditorFooter", "deleteTierTitle", "deleteTierMessage", "tierNamePlaceholder", "chanceAccessibility",
        "ruleFavors", "ruleEven", "ruleJoin", "strengthGentle", "strengthNormal", "strengthStrong", "directionSeniorsMore",
        "directionJuniorsMore", "directionEven", "directionLabel", "strengthLabel", "chancesSectionTitle", "taskSectionTitle",
        "taskPlaceholder", "resultTaskHeading", "breakdownTitle", "breakdownPerPerson", "breakdownTotal", "breakdownFooter",
        "breakdownHint", "spinAgain", "excludeAndNext", "restoreAll", "restore", "excludedBadge", "lastPickedBadge",
        "lightenLastPicked", "lightenLastPickedFooter", "nextTaskTitle", "nextTaskMessage", "excludeAndSpin", "decisionsTitle",
        "decisionNoTask", "breakdownLastPickedNote", "remainingOne", "settings", "soundSection", "soundEffects", "haptics",
        "soundFooter", "appearance", "appearanceSystem", "appearanceLight", "appearanceDark", "about", "version", "licenses",
        "copyright", "groups", "saveCurrentGroup", "groupNameTitle", "groupNamePlaceholder", "save", "loadGroupTitle",
        "loadGroupMessage", "load", "overwriteGroup", "renameGroup", "groupsLimitFree", "groupsEmpty", "groupSummary", "share",
        "shareDecidedWithTask", "shareDecided", "shareHashtag", "sharePerPerson", "shareVideo", "shareVideoMaking",
        "shareVideoFailed", "videoHeading", "videoHeadingTask", "proTitle", "proSubtitle", "proBenefitNoAds",
        "proBenefitNoAdsDetail", "proBenefitGroups", "proBenefitGroupsDetail", "proBenefitThemes", "proBenefitThemesDetail",
        "proFreeNote", "proBuy", "proRestore", "proOwned", "proFailed", "proPending", "proUnavailable", "proSeeMore",
        "wheelThemeSection", "themeStandard", "themeVivid", "themeSakura", "themeWashi", "themeProNote", "stamp", "spinEffects",
        "spinEffectsFooter", "adPrivacySettings"
    ] + taskSuggestionKeys + RosterTemplate.allCases.flatMap(\.tierKeys)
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
