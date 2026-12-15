import SwiftUI
import UIKit

/// ホーム画面。先頭に題名・盤面・結果・スピンのボタン、その下に立場ごとのメンバーの欄を並べる。
/// `List` にして、行のスワイプでの削除・キーボードの扱いを標準のまま使う。
struct HomeScreen: View {
    @Bindable var model: HomeModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showingTierEditor = false
    @State private var pendingTemplate: RosterTemplate?
    @State private var showingBreakdown = false

    var body: some View {
        // バーには題名を出さない（先頭の見出しに出す）。スクロールした内容がステータスバーの下に透けないよう、バーの縁の効果を使う。
        // 設定のボタンは、設定画面の PR でこのバーに置く
        NavigationStack {
            list
                .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var list: some View {
        List {
            Section {
                header
                RuleCapsule(kind: model.roster.ruleKind) { showingBreakdown = true }
                    .frame(maxWidth: .infinity)
                WheelView(
                    entries: model.entries,
                    layout: model.layout,
                    rotation: model.rotation,
                    motion: model.motion,
                    highlight: model.spinning ? nil : model.outcome?.index,
                    animated: !reduceMotion
                )
                .frame(maxWidth: Theme.Layout.wheelMaxDiameter)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("wheel")
                ResultLine(
                    heading: resultHeading,
                    outcome: model.spinning ? nil : model.outcome,
                    spinCount: model.spinCount,
                    reduceMotion: reduceMotion
                )
                spinButton
            }
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))

            TaskSection(model: model)
            ChancesSection(model: model)

            ForEach(Array(model.roster.tiers.enumerated()), id: \.element.id) { rank, tier in
                TierSection(model: model, tier: tier, rank: rank)
            }

            Section {
                Button(L10n.editTiers, systemImage: "list.bullet.indent") { showingTierEditor = true }
                    .accessibilityIdentifier("edit_tiers")
                Menu {
                    ForEach(RosterTemplate.allCases) { template in
                        Button(L10n.templateTitle(template)) { pendingTemplate = template }
                    }
                } label: {
                    Label(L10n.chooseTemplate, systemImage: "square.grid.2x2")
                }
                .accessibilityIdentifier("choose_template")
            }
            .font(Theme.Typography.font(.body))
            .foregroundStyle(Theme.shuText)
            .listRowBackground(Theme.card)
            .disabled(!model.canEdit)

            Section {
                CopyrightNoticeView()
            }
            .listRowBackground(Color.clear)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.paper)
        .frame(maxWidth: Theme.Layout.contentMaxWidth)
        .frame(maxWidth: .infinity)
        .background(Theme.paper)
        .sheet(isPresented: $showingTierEditor) {
            TierEditorSheet(model: model)
        }
        .sheet(isPresented: $showingBreakdown) {
            RuleBreakdownSheet(roster: model.roster)
                .presentationDetents([.medium, .large])
        }
        .confirmationDialog(
            pendingTemplate.map(L10n.templateConfirmTitle) ?? "",
            isPresented: Binding(get: { pendingTemplate != nil }, set: { if !$0 { pendingTemplate = nil } }),
            titleVisibility: .visible,
            presenting: pendingTemplate
        ) { template in
            Button(L10n.replace, role: .destructive) { model.apply(template) }
            Button(L10n.cancel, role: .cancel) {}
        } message: { _ in
            Text(L10n.templateConfirmMessage)
        }
        .onChange(of: model.outcome) { _, outcome in
            guard let outcome else { return }
            AccessibilityNotification.Announcement(L10n.resultAnnouncement(outcome.label)).post()
        }
    }

    /// 結果の見出し。お題があれば「{お題}は」、無ければ「決定！」（SPEC §6）。
    private var resultHeading: String {
        model.roster.task.isEmpty ? L10n.resultDecided : L10n.resultTaskHeading(model.roster.task)
    }

    private var header: some View {
        VStack(spacing: 4) {
            Text(L10n.appName)
                .font(Theme.Typography.font(.largeTitle, weight: .black))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            Text(L10n.tagline)
                .font(Theme.Typography.font(.subheadline))
                .foregroundStyle(Theme.subInk)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    private var spinButton: some View {
        VStack(spacing: 8) {
            Button(action: spin) {
                Text(model.spinning ? L10n.spinning : L10n.spin)
                    .font(Theme.Typography.font(.title3, weight: .black))
                    .foregroundStyle(Theme.onShu)
                    .frame(maxWidth: 280, minHeight: Theme.Layout.spinButtonHeight)
                    .background(Capsule().fill(Theme.shu))
                    .contentShape(Capsule())
            }
            .buttonStyle(PressScaleButtonStyle())
            .disabled(!model.canSpin)
            .opacity(model.canSpin || model.spinning ? 1 : 0.4)
            .accessibilityIdentifier("spin_button")

            if !model.roster.canSpin {
                Text(L10n.needMoreMembers)
                    .font(Theme.Typography.font(.footnote))
                    .foregroundStyle(Theme.subInk)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func spin() {
        // 名前の入力中ならキーボードを閉じてから回す（盤面の回転は `WheelView` の `.animation` が補間するので、閉じる動きに巻き込まれない）
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        guard let next = model.beginSpin(reducedMotion: reduceMotion) else { return }
        if reduceMotion {
            // 回さずに結果を出す。完了は保険のタイマー（`Config.reducedMotionSpinDuration`）に任せる
            model.rotation = next
        } else {
            withAnimation(Theme.spinAnimation(model.motion)) {
                model.rotation = next
            } completion: {
                model.finishSpin()
            }
        }
    }
}

/// 立場 1 つの欄。見出し（色・名前・人数）、参加者の行（名前の入力・当たる確率・スワイプで削除）、追加のボタン。
private struct TierSection: View {
    @Bindable var model: HomeModel
    let tier: Tier
    let rank: Int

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
                    color: Theme.tierColor(rank: rank),
                    chance: entry.flatMap { total > 0 ? $0.weight / total : nil }
                ) { name in
                    model.renameMember(member.id, to: name)
                }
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
                    .fill(Theme.tierColor(rank: rank))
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
private struct PressScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(duration: 0.2, bounce: 0.4), value: configuration.isPressed)
    }
}

/// 結果の 1 行（見出しと、止まった人の名前を立場の色の帯で）。結果が無いときも同じ高さを取り、盤面とボタンが動かないようにする。
private struct ResultLine: View {
    let heading: String
    let outcome: SpinOutcome?
    let spinCount: Int
    let reduceMotion: Bool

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
                        .background(Capsule().fill(Theme.tierColor(rank: outcome.tierRank)))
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

#Preview {
    HomeScreen(model: HomeModel(roster: Roster(template: .senpaiKohai, tierNames: ["先輩", "同期", "後輩"])))
}
