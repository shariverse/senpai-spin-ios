import SwiftUI

/// 参加者 1 人の行。立場の色・名前の入力欄・当たる確率を並べる。
///
/// 入力欄は行の中に文字を持ち、変わるたびに `Config.maxNameLength` 文字までに切って `onRename` に渡す
/// （モデルの値だけで切ると、上限で打った文字が入力欄に残ることがあるため）。外から名前が変わったとき（テンプレートの選び直しなど）は入力欄も合わせる。
struct MemberRow: View {
    let name: String
    /// 名前が空のときの呼び名（「先輩 1」）。入力欄の案内に出す。
    let placeholder: String
    let color: Color
    /// 当たる確率（0...1）。外した人は nil。
    let chance: Double?
    let onRename: (String) -> Void

    @State private var text: String

    init(name: String, placeholder: String, color: Color, chance: Double?, onRename: @escaping (String) -> Void) {
        self.name = name
        self.placeholder = placeholder
        self.color = color
        self.chance = chance
        self.onRename = onRename
        _text = State(initialValue: name)
    }

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(color)
                .frame(width: 6, height: 24)
                .accessibilityHidden(true)
            TextField(text: $text, prompt: Text(placeholder).foregroundStyle(Theme.subInk)) {
                Text(placeholder)
            }
            .font(Theme.Typography.font(.body))
            .foregroundStyle(Theme.ink)
            .submitLabel(.done)
            .onChange(of: text) { _, newValue in
                let clipped = Roster.clipped(newValue)
                if clipped != newValue {
                    text = clipped
                }
                onRename(clipped)
            }
            .onChange(of: name) { _, newValue in
                if newValue != text { text = newValue }
            }
            if let chance {
                Text(chance.formatted(.percent.precision(.fractionLength(0))))
                    .font(Theme.Typography.font(.subheadline))
                    .foregroundStyle(Theme.subInk)
                    .accessibilityLabel(L10n.chanceAccessibility(chance.formatted(.percent.precision(.fractionLength(0)))))
            }
        }
    }
}
