import SwiftUI

/// 名前を付けたグループの一覧（SPEC §8）。今のメンバーの保存、押して読み込み、名前の変更・上書き・削除。
/// 無料は `Config.freeGroupLimit` 個までで、上限に達したら保存のボタンを押せなくして理由を出す。
struct GroupsSheet: View {
    @Bindable var groups: GroupsModel
    /// 今の状態（保存・上書きに使う）。
    let current: Roster
    let onLoad: (SavedGroup) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var naming: Naming?
    @State private var nameText = ""
    @State private var pendingLoad: SavedGroup?
    @State private var showingPro = false

    /// 名前の入力の用途（新しく保存する・名前を変える）。
    private enum Naming: Identifiable {
        case new
        case rename(SavedGroup.ID)

        var id: String {
            switch self {
            case .new: "new"
            case let .rename(id): id.uuidString
            }
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button(L10n.saveCurrentGroup, systemImage: "square.and.arrow.down") {
                        nameText = current.task.isEmpty ? "\(L10n.groups) \(groups.groups.count + 1)" : current.task
                        naming = .new
                    }
                    .foregroundStyle(groups.canSaveMore ? Theme.shuText : Theme.subInk)
                    .disabled(!groups.canSaveMore)
                    .accessibilityIdentifier("save_group")
                    if !groups.canSaveMore {
                        Button(L10n.proSeeMore, systemImage: "sparkles") { showingPro = true }
                            .foregroundStyle(Theme.shuText)
                            .accessibilityIdentifier("groups_pro")
                    }
                } footer: {
                    if !groups.isPro {
                        Text(L10n.groupsLimitFree)
                            .font(Theme.Typography.listSectionFooter)
                            .foregroundStyle(Theme.subInk)
                    }
                }

                Section {
                    if groups.groups.isEmpty {
                        Text(L10n.groupsEmpty)
                            .font(Theme.Typography.font(.subheadline))
                            .foregroundStyle(Theme.subInk)
                    }
                    ForEach(groups.groups) { group in
                        row(group)
                    }
                    .onDelete { offsets in
                        for index in offsets {
                            groups.delete(groups.groups[index].id)
                        }
                    }
                }
            }
            .font(Theme.Typography.font(.body))
            .foregroundStyle(Theme.ink)
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .bannerAdInset()
            .navigationTitle(L10n.groups)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(L10n.groups)
                        .font(Theme.Typography.font(.headline))
                        .foregroundStyle(Theme.ink)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.done) { dismiss() }
                        .font(Theme.Typography.barButton)
                        .accessibilityIdentifier("groups_done")
                }
            }
            .sheet(isPresented: $showingPro) {
                ProSheet()
            }
            .alert(L10n.groupNameTitle, isPresented: Binding(get: { naming != nil }, set: { if !$0 { naming = nil } })) {
                TextField(L10n.groupNamePlaceholder, text: $nameText)
                    .accessibilityIdentifier("group_name_field")
                Button(L10n.save) { commitName() }
                    .accessibilityIdentifier("group_name_save")
                Button(L10n.cancel, role: .cancel) {}
            }
            .confirmationDialog(
                pendingLoad.map { L10n.loadGroupTitle($0.name) } ?? "",
                isPresented: Binding(get: { pendingLoad != nil }, set: { if !$0 { pendingLoad = nil } }),
                titleVisibility: .visible,
                presenting: pendingLoad
            ) { group in
                Button(L10n.load) {
                    onLoad(group)
                    dismiss()
                }
                .accessibilityIdentifier("load_group_confirm")
                Button(L10n.cancel, role: .cancel) {}
            } message: { _ in
                Text(L10n.loadGroupMessage)
            }
        }
    }

    private func row(_ group: SavedGroup) -> some View {
        Button {
            pendingLoad = group
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(group.name)
                    .font(Theme.Typography.font(.body, weight: .bold))
                    .foregroundStyle(Theme.ink)
                Text(L10n.groupSummary(group.roster))
                    .font(Theme.Typography.font(.footnote))
                    .foregroundStyle(Theme.subInk)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("group_row")
        .swipeActions(edge: .leading) {
            Button(L10n.overwriteGroup, systemImage: "arrow.triangle.2.circlepath") {
                groups.overwrite(group.id, with: current)
            }
            .tint(Theme.shu)
        }
        .contextMenu {
            Button(L10n.renameGroup, systemImage: "pencil") {
                nameText = group.name
                naming = .rename(group.id)
            }
            Button(L10n.overwriteGroup, systemImage: "arrow.triangle.2.circlepath") {
                groups.overwrite(group.id, with: current)
            }
            Button(L10n.delete, systemImage: "trash", role: .destructive) {
                groups.delete(group.id)
            }
        }
    }

    private func commitName() {
        switch naming {
        case .new: groups.save(name: nameText, roster: current)
        case let .rename(id): groups.rename(id, to: nameText)
        case nil: break
        }
        naming = nil
    }
}
