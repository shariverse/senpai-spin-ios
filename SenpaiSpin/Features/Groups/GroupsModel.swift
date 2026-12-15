import Foundation
import Observation

/// 名前を付けたグループの一覧（SPEC §8）。保存・名前の変更・上書き・削除を受け持ち、変えるたびに `GroupStore` へ保存する。
/// 読み込み（今の状態を置き換える）は `HomeModel.load(_:)`。
@MainActor
@Observable
final class GroupsModel {
    private(set) var groups: [SavedGroup]
    /// Pro を買っているか（上限なしで保存できる）。Pro の PR で購入の状態とつなぐ。
    var isPro = false

    private let store: GroupStore?

    init(groups: [SavedGroup] = [], store: GroupStore? = nil) {
        self.groups = groups
        self.store = store
    }

    convenience init(store: GroupStore) {
        self.init(groups: store.load(), store: store)
    }

    /// もう 1 つ保存できるか（無料は `Config.freeGroupLimit` 個まで）。
    var canSaveMore: Bool { GroupLimit.canSaveMore(count: groups.count, isPro: isPro) }

    /// 今の状態 `roster` を名前 `name` で保存する。上限に達している・名前が空なら何もしない。
    func save(name: String, roster: Roster) {
        let group = SavedGroup(name: name, roster: roster)
        guard canSaveMore, !group.name.isEmpty else { return }
        groups.append(group)
        persist()
    }

    /// グループを今の状態 `roster` で上書きする（名前はそのまま）。
    func overwrite(_ id: SavedGroup.ID, with roster: Roster) {
        guard let index = groups.firstIndex(where: { $0.id == id }) else { return }
        groups[index] = SavedGroup(id: id, name: groups[index].name, roster: roster)
        persist()
    }

    /// 名前を変える。前後の空白を除いて空なら変えない。
    func rename(_ id: SavedGroup.ID, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = groups.firstIndex(where: { $0.id == id }) else { return }
        groups[index].name = Roster.clipped(trimmed)
        persist()
    }

    func delete(_ id: SavedGroup.ID) {
        groups.removeAll { $0.id == id }
        persist()
    }

    private func persist() {
        store?.save(groups)
    }
}
