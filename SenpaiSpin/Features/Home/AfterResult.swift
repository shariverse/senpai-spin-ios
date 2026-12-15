import SwiftUI

/// 結果のあとの操作（SPEC §6）。「外して次を決める」と「みんなを戻す」。もう 1 回はスピンのボタンが「もう1回」になる。
struct ResultActions: View {
    /// 外して次を決められるか（外したあとも 2 人以上が残る）。
    let canExclude: Bool
    /// 戻すものがあるか（外した人・決まったこと）。
    let canRestore: Bool
    let onExclude: () -> Void
    let onRestoreAll: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            if canExclude {
                Button(action: onExclude) {
                    Label(L10n.excludeAndNext, systemImage: "arrow.turn.down.right")
                        .font(Theme.Typography.font(.subheadline, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(Theme.card))
                        .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("exclude_and_next")
            }
            if canRestore {
                Button(action: onRestoreAll) {
                    Label(L10n.restoreAll, systemImage: "arrow.uturn.backward")
                        .font(Theme.Typography.font(.subheadline))
                        .foregroundStyle(Theme.shuText)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("restore_all")
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// 決まったことの一覧（お題と当たった人を、決まった順に）。2 つ以上決まったら結果の下に出す。
struct DecisionsCard: View {
    let decisions: [Decision]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.decisionsTitle)
                .font(Theme.Typography.font(.subheadline, weight: .bold))
                .foregroundStyle(Theme.subInk)
            ForEach(decisions) { decision in
                HStack(spacing: 10) {
                    Text(decision.task.isEmpty ? L10n.decisionNoTask : decision.task)
                        .font(Theme.Typography.font(.subheadline))
                        .foregroundStyle(Theme.subInk)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(decision.label)
                        .font(Theme.Typography.font(.body, weight: .bold))
                        .foregroundStyle(Theme.onTier)
                        .lineLimit(1)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Theme.tierColor(rank: decision.tierRank)))
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(14)
        .frame(maxWidth: 360, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.line, lineWidth: 1))
        .frame(maxWidth: .infinity)
        .accessibilityIdentifier("decisions")
    }
}

/// 「外して次を決める」のシート。次のお題を入れて（候補から選べる）、当たった人を外して回す。
struct NextTaskSheet: View {
    /// 外す人の呼び名。
    let winner: String
    /// もう決まったお題（候補の後ろに回す）。
    let usedTasks: [String]
    let onSpin: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var task = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text(L10n.nextTaskMessage(winner))
                    .font(Theme.Typography.font(.subheadline))
                    .foregroundStyle(Theme.subInk)
                TextField(text: $task, prompt: Text(L10n.taskPlaceholder).foregroundStyle(Theme.subInk)) {
                    Text(L10n.taskSectionTitle)
                }
                .font(Theme.Typography.font(.body))
                .foregroundStyle(Theme.ink)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.line, lineWidth: 1))
                .submitLabel(.go)
                .onSubmit(spin)
                .onChange(of: task) { _, newValue in
                    let clipped = Roster.clipped(newValue)
                    if clipped != newValue { task = clipped }
                }
                .accessibilityIdentifier("next_task_field")

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(suggestions, id: \.self) { suggestion in
                            Button(suggestion) { task = suggestion }
                                .font(Theme.Typography.font(.subheadline))
                                .foregroundStyle(task == suggestion ? Theme.onShu : Theme.ink)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(task == suggestion ? Theme.shu : Theme.card))
                                .overlay(Capsule().strokeBorder(Theme.line, lineWidth: task == suggestion ? 0 : 1))
                                .buttonStyle(.plain)
                        }
                    }
                }

                Button(action: spin) {
                    Text(L10n.excludeAndSpin)
                        .font(Theme.Typography.font(.title3, weight: .black))
                        .foregroundStyle(Theme.onShu)
                        .frame(maxWidth: .infinity, minHeight: Theme.Layout.spinButtonHeight)
                        .background(Capsule().fill(Theme.shu))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("next_task_spin")
                Spacer(minLength: 0)
            }
            .padding(Theme.Layout.screenPadding)
            .background(Theme.paper)
            .navigationTitle(L10n.nextTaskTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(L10n.nextTaskTitle)
                        .font(Theme.Typography.font(.headline))
                        .foregroundStyle(Theme.ink)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.cancel) { dismiss() }
                        .font(Theme.Typography.barButton)
                }
            }
        }
    }

    /// 候補（決まったお題は後ろに回す）。
    private var suggestions: [String] {
        let all = L10n.taskSuggestions
        return all.filter { !usedTasks.contains($0) } + all.filter { usedTasks.contains($0) }
    }

    private func spin() {
        onSpin(task)
        dismiss()
    }
}
