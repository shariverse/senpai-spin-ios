import SwiftUI

/// アプリの外観（ライト・ダーク）をどう決めるか。設定の「外観」で選び、`Config.appearanceModeKey` に保存する。
/// 保存値は `rawValue` なので、名前を変えると保存済みの値が読めなくなる（既定に戻る）。
/// 共有画像・共有動画には当てない（外観に依らず同じ見た目で書き出す）。
enum AppearanceMode: String, CaseIterable, Sendable {
    /// 端末の外観の設定に従う。
    case system
    /// 端末の設定に依らずライト。
    case light
    /// 端末の設定に依らずダーク。
    case dark

    /// 未設定のときの値。端末の外観に従う。
    static let `default` = AppearanceMode.system

    /// 保存値から読む。未設定・読めない値は既定（`system`）として読む（`@AppStorage` の RawRepresentable の読み方と同じ）。
    init(storedValue: String?) {
        self = storedValue.flatMap(AppearanceMode.init(rawValue:)) ?? .default
    }

    /// SwiftUI に渡す外観。`system` は nil（上書きしない）。
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}
