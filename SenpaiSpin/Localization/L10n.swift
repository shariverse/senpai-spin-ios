import Foundation

/// 文言の入口。実体は `Localizable.xcstrings`（英語・日本語）で、鍵で引く。
/// 表示言語は OS の設定に従う（設定アプリのアプリ別言語も有効）。アプリ内での切り替えは持たない。
/// 鍵を足したら `Localizable.xcstrings` に両方の言語の値を足す（`L10nTests` が確かめる）。
enum L10n {
    static var appName: String { tr("appName") }
    static var tagline: String { tr("tagline") }
    static var spin: String { tr("spin") }
    static var spinning: String { tr("spinning") }
    static var resultDecided: String { tr("resultDecided") }
    static func resultAnnouncement(_ label: String) -> String { fmt("resultAnnouncement", label) }
    static var needMoreMembers: String { tr("needMoreMembers") }
    static func wheelAccessibilityLabel(_ count: Int) -> String { fmt("wheelAccessibilityLabel", count) }

    /// 最初の起動で始める「先輩・後輩」の立場の名前（上から）。
    static var starterTierNames: [String] { [tr("tierSenpai"), tr("tierPeer"), tr("tierKohai")] }

    /// 鍵の一覧（`L10nTests` が両方の言語に値があることを確かめる）。
    static let keys = [
        "appName", "tagline", "spin", "spinning", "resultDecided", "resultAnnouncement", "needMoreMembers",
        "wheelAccessibilityLabel", "tierSenpai", "tierPeer", "tierKohai"
    ]

    private static func tr(_ key: String) -> String {
        String(localized: String.LocalizationValue(key))
    }

    private static func fmt(_ key: String, _ args: CVarArg...) -> String {
        String(format: tr(key), locale: .current, arguments: args)
    }
}
