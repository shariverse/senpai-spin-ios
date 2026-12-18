import SwiftUI

// ホーム画面（`HomeScreen`）の部品。

/// 立場 1 つの欄。見出し（色・名前・人数）、参加者の行（名前の入力・当たる確率・スワイプで削除）、追加のボタン。
struct TierSection: View {
    @Bindable var model: HomeModel
    let tier: Tier
    let rank: Int
    @Environment(\.wheelTheme) private var wheelTheme

    var body: some View {
        let members = model.roster.members(in: tier.id)
        let entries = model.entries
        let total = entries.reduce(0) { $0 + $1.weight }
        Section {
            ForEach(members) { member in
                let entry = entries.first { $0.memberID == member.id }
                MemberRow(
                    name: member.name,
                    placeholder: model.roster.displayName(of: Member(id: member.id, name: "", tierID: member.tierID)),
                    color: Theme.tierColor(rank: rank, theme: wheelTheme),
                    chance: entry.flatMap { total > 0 ? $0.weight / total : nil },
                    isExcluded: model.roster.excluded.contains(member.id),
                    isLastPicked: model.roster.lastPicked == member.id,
                    onRestore: { model.restore(member.id) },
                    onRename: { name in model.renameMember(member.id, to: name) }
                )
                .id(member.id)
            }
            .onDelete { offsets in
                for index in offsets {
                    model.removeMember(members[index].id)
                }
            }

            if model.roster.canAddMember {
                Button(L10n.addMember(tier.name), systemImage: "plus.circle.fill") {
                    model.addMember(to: tier.id)
                }
                .font(Theme.Typography.font(.body))
                .foregroundStyle(Theme.shuText)
                .accessibilityIdentifier("add_member_\(rank)")
            }
        } header: {
            HStack(spacing: 8) {
                Circle()
                    .fill(Theme.tierColor(rank: rank, theme: wheelTheme))
                    .frame(width: 12, height: 12)
                Text(tier.name)
                    .font(Theme.Typography.listSectionHeader)
                    .foregroundStyle(Theme.ink)
                Spacer()
                Text(L10n.memberCount(members.count))
                    .font(Theme.Typography.font(.footnote))
                    .foregroundStyle(Theme.subInk)
            }
            .textCase(nil)
        } footer: {
            if !model.roster.canAddMember && rank == model.roster.tiers.count - 1 {
                Text(L10n.membersLimit)
                    .font(Theme.Typography.listSectionFooter)
                    .foregroundStyle(Theme.subInk)
            }
        }
        .listRowBackground(Theme.card)
        .disabled(!model.canEdit)
    }
}

/// 押している間だけ少し縮めるボタンの見た目。
struct PressScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(duration: 0.2, bounce: 0.4), value: configuration.isPressed)
    }
}

/// 結果の 1 行（見出しと、止まった人の名前を立場の色の帯で）。結果が無いときも同じ高さを取り、盤面とボタンが動かないようにする。
struct ResultLine: View {
    let heading: String
    let outcome: SpinOutcome?
    let spinCount: Int
    let reduceMotion: Bool
    /// 名前の帯に「決定」のはんこを押すか（結果の演出が ON）。
    var showsStamp = true
    @Environment(\.wheelTheme) private var wheelTheme

    var body: some View {
        ZStack {
            if let outcome {
                VStack(spacing: 6) {
                    Text(heading)
                        .font(Theme.Typography.font(.headline))
                        .foregroundStyle(Theme.shuText)
                    Text(outcome.label)
                        .font(Theme.Typography.font(.title2, weight: .black))
                        .foregroundStyle(Theme.onTier)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Theme.tierColor(rank: outcome.tierRank, theme: wheelTheme)))
                        .overlay(alignment: .topTrailing) {
                            if showsStamp {
                                ResultStamp(animated: !reduceMotion)
                                    .offset(x: 30, y: -18)
                            }
                        }
                }
                .id(spinCount)
                .transition(reduceMotion ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("result")
            }
        }
        .frame(maxWidth: .infinity, minHeight: 84)
        .animation(reduceMotion ? nil : Theme.revealAnimation, value: outcome)
    }
}

/// 共有画像を焼き直す鍵（結果・参加者・回転角）。
struct ShareImageKey: Equatable {
    let outcome: SpinOutcome?
    let roster: Roster
    let rotation: Double
    let theme: WheelTheme
}
