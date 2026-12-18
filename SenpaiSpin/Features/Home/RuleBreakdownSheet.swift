import SwiftUI

/// 当たりやすさの内訳（SPEC §4）。立場ごとに、人数・1 人あたりの確率・立場全体の確率を並べる。
/// 重みの数値そのものは出さず、% だけを出す（向きと差のつけ方は言葉で選ぶため）。
struct RuleBreakdownSheet: View {
    let roster: Roster
    @Environment(\.dismiss) private var dismiss
    @Environment(\.wheelTheme) private var wheelTheme

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(roster.tierShares) { share in
                        row(share)
                    }
                } header: {
                    Text(L10n.ruleSentence(roster.ruleKind))
                        .font(Theme.Typography.listSectionHeader)
                        .foregroundStyle(Theme.ink)
                        .textCase(nil)
                } footer: {
                    Text(footer)
                        .font(Theme.Typography.listSectionFooter)
                        .foregroundStyle(Theme.subInk)
                }
                .listRowBackground(Theme.card)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .navigationTitle(L10n.breakdownTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(L10n.breakdownTitle)
                        .font(Theme.Typography.font(.headline))
                        .foregroundStyle(Theme.ink)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.done) { dismiss() }
                        .font(Theme.Typography.barButton)
                        .accessibilityIdentifier("breakdown_done")
                }
            }
        }
    }

    private func row(_ share: TierShare) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Theme.tierColor(rank: share.rank, theme: wheelTheme))
                .frame(width: 14, height: 14)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(share.name)
                    .font(Theme.Typography.font(.body, weight: .bold))
                    .foregroundStyle(Theme.ink)
                Text(L10n.memberCount(share.headcount))
                    .font(Theme.Typography.font(.footnote))
                    .foregroundStyle(Theme.subInk)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(L10n.breakdownPerPerson(Self.percent(share.perPerson)))
                    .font(Theme.Typography.font(.body, weight: .bold))
                    .foregroundStyle(Theme.ink)
                Text(L10n.breakdownTotal(Self.percent(share.total)))
                    .font(Theme.Typography.font(.footnote))
                    .foregroundStyle(Theme.subInk)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// 注記。前回の人を当たりにくくしていて、その人が盤面にいれば、そのことも書き足す。
    private var footer: String {
        guard roster.rule.lightenLastPicked,
              let last = roster.entries.first(where: \.isLastPicked)
        else { return L10n.breakdownFooter }
        return [L10n.breakdownFooter, L10n.breakdownLastPickedNote(last.label)].joined(separator: "\n")
    }

    /// 百分率（小数 1 桁まで。10% 以上は整数）。
    static func percent(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(value >= 0.1 ? 0...0 : 0...1)))
    }
}

#Preview {
    RuleBreakdownSheet(roster: Roster(template: .senpaiKohai, tierNames: ["先輩", "同期", "後輩"]))
}
