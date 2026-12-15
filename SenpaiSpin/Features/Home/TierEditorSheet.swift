import SwiftUI

/// 立場の編集（SPEC §7.2）。名前の変更・追加・削除・並べ替え。上にある立場ほど序列が上。
/// 参加者のいる立場は、消す前に確かめる（その立場の参加者も消えるため）。
struct TierEditorSheet: View {
    @Bindable var model: HomeModel
    @Environment(\.dismiss) private var dismiss
    @State private var pendingDeletion: Tier?
    @Environment(\.wheelTheme) private var wheelTheme

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Array(model.roster.tiers.enumerated()), id: \.element.id) { rank, tier in
                        TierNameRow(name: tier.name, color: Theme.tierColor(rank: rank, theme: wheelTheme)) { name in
                            model.renameTier(tier.id, to: name)
                        }
                        .deleteDisabled(!model.roster.canRemoveTier)
                    }
                    .onMove { source, destination in
                        model.moveTiers(fromOffsets: source, toOffset: destination)
                    }
                    .onDelete { offsets in
                        guard let index = offsets.first else { return }
                        let tier = model.roster.tiers[index]
                        if model.roster.members(in: tier.id).isEmpty {
                            model.removeTier(tier.id)
                        } else {
                            pendingDeletion = tier
                        }
                    }
                    if model.roster.canAddTier {
                        Button(L10n.addTier, systemImage: "plus.circle.fill") { model.addTier() }
                            .foregroundStyle(Theme.shuText)
                            .accessibilityIdentifier("add_tier")
                    }
                } footer: {
                    Text(footer)
                        .font(Theme.Typography.listSectionFooter)
                        .foregroundStyle(Theme.subInk)
                }
                .listRowBackground(Theme.card)
            }
            .environment(\.editMode, .constant(.active))
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .bannerAdInset()
            .navigationTitle(L10n.editTiers)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(L10n.editTiers)
                        .font(Theme.Typography.font(.headline))
                        .foregroundStyle(Theme.ink)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.done) { dismiss() }
                        .font(Theme.Typography.barButton)
                        .accessibilityIdentifier("tier_editor_done")
                }
            }
            .alert(
                pendingDeletion.map { L10n.deleteTierTitle($0.name) } ?? "",
                isPresented: Binding(get: { pendingDeletion != nil }, set: { if !$0 { pendingDeletion = nil } }),
                presenting: pendingDeletion
            ) { tier in
                Button(L10n.delete, role: .destructive) { model.removeTier(tier.id) }
                Button(L10n.cancel, role: .cancel) {}
            } message: { _ in
                Text(L10n.deleteTierMessage)
            }
        }
    }
}

extension TierEditorSheet {
    /// 注記。上限に達していたら、それも書き足す。
    private var footer: String {
        guard !model.roster.canAddTier else { return L10n.tierEditorFooter }
        return [L10n.tierEditorFooter, L10n.tiersLimit].joined(separator: "\n")
    }
}

/// 立場の名前の行。入力中の文字は行が持ち、確定したとき（Return・フォーカスが外れた）だけ `onCommit` に渡す。
/// 空のまま確定したら元の名前に戻す（立場の名前は「先輩 1」のような呼び名の元になるため空にしない）。
private struct TierNameRow: View {
    let name: String
    let color: Color
    let onCommit: (String) -> Void

    @State private var text: String
    @FocusState private var focused: Bool

    init(name: String, color: Color, onCommit: @escaping (String) -> Void) {
        self.name = name
        self.color = color
        self.onCommit = onCommit
        _text = State(initialValue: name)
    }

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(color)
                .frame(width: 14, height: 14)
                .accessibilityHidden(true)
            TextField(L10n.tierNamePlaceholder, text: $text)
                .font(Theme.Typography.font(.body))
                .foregroundStyle(Theme.ink)
                .focused($focused)
                .submitLabel(.done)
                .onSubmit(commit)
                .onChange(of: text) { _, newValue in
                    let clipped = Roster.clipped(newValue)
                    if clipped != newValue { text = clipped }
                }
                .onChange(of: focused) { _, isFocused in
                    if !isFocused { commit() }
                }
                .onChange(of: name) { _, newValue in
                    if !focused { text = newValue }
                }
                .onDisappear(perform: commit)
        }
    }

    private func commit() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            text = name
        } else {
            onCommit(trimmed)
        }
    }
}
