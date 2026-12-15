import SwiftUI

/// お題の欄（SPEC §7.3）。自由入力（20 文字まで）と候補のボタン。
struct TaskSection: View {
    @Bindable var model: HomeModel
    @State private var text = ""

    var body: some View {
        Section {
            TextField(text: $text, prompt: Text(L10n.taskPlaceholder).foregroundStyle(Theme.subInk)) {
                Text(L10n.taskSectionTitle)
            }
            .font(Theme.Typography.font(.body))
            .foregroundStyle(Theme.ink)
            .submitLabel(.done)
            .accessibilityIdentifier("task_field")
            .onAppear { text = model.roster.task }
            .onChange(of: text) { _, newValue in
                let clipped = Roster.clipped(newValue)
                if clipped != newValue { text = clipped }
                model.setTask(clipped)
            }
            .onChange(of: model.roster.task) { _, newValue in
                if newValue != text { text = newValue }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(L10n.taskSuggestions, id: \.self) { suggestion in
                        Button(suggestion) { text = suggestion }
                            .font(Theme.Typography.font(.subheadline))
                            .foregroundStyle(text == suggestion ? Theme.onShu : Theme.ink)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(text == suggestion ? Theme.shu : Theme.paper))
                            .overlay(Capsule().strokeBorder(Theme.line, lineWidth: text == suggestion ? 0 : 1))
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(text == suggestion ? .isSelected : [])
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            Text(L10n.taskSectionTitle)
                .font(Theme.Typography.listSectionHeader)
                .foregroundStyle(Theme.ink)
                .textCase(nil)
        }
        .listRowBackground(Theme.card)
        .disabled(!model.canEdit)
    }
}

/// 当たりやすさの欄（SPEC §7.3）。当たりやすい側と差のつけ方を言葉の選択肢で選ぶ（数値は出さない）。
struct ChancesSection: View {
    @Bindable var model: HomeModel

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.directionLabel)
                    .font(Theme.Typography.font(.subheadline))
                    .foregroundStyle(Theme.subInk)
                Picker(L10n.directionLabel, selection: Binding(get: { model.roster.rule.direction }, set: { model.setDirection($0) })) {
                    ForEach(WeightDirection.allCases, id: \.self) { direction in
                        Text(L10n.directionName(direction)).tag(direction)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .accessibilityIdentifier("direction_picker")
            }
            .padding(.vertical, 4)

            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.strengthLabel)
                    .font(Theme.Typography.font(.subheadline))
                    .foregroundStyle(Theme.subInk)
                Picker(L10n.strengthLabel, selection: Binding(get: { model.roster.rule.strength }, set: { model.setStrength($0) })) {
                    ForEach(WeightStrength.allCases, id: \.self) { strength in
                        Text(L10n.strengthName(strength)).tag(strength)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .accessibilityIdentifier("strength_picker")
            }
            .padding(.vertical, 4)
            .disabled(!model.roster.usesStrength)
            .opacity(model.roster.usesStrength ? 1 : 0.45)

            Toggle(isOn: Binding(get: { model.roster.rule.lightenLastPicked }, set: { model.setLightenLastPicked($0) })) {
                Text(L10n.lightenLastPicked)
                    .font(Theme.Typography.font(.body))
                    .foregroundStyle(Theme.ink)
            }
            .tint(Theme.shu)
            .accessibilityIdentifier("lighten_last_picked")
        } header: {
            Text(L10n.chancesSectionTitle)
                .font(Theme.Typography.listSectionHeader)
                .foregroundStyle(Theme.ink)
                .textCase(nil)
        } footer: {
            Text(L10n.lightenLastPickedFooter)
                .font(Theme.Typography.listSectionFooter)
                .foregroundStyle(Theme.subInk)
        }
        .listRowBackground(Theme.card)
        .disabled(!model.canEdit)
    }
}

/// 盤面の上に出すルールの 1 文（SPEC §4）。押すと内訳を出す。
struct RuleCapsule: View {
    let kind: RuleKind
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "chart.pie.fill")
                    .foregroundStyle(Theme.shuText)
                Text(L10n.ruleSentence(kind))
                    .font(Theme.Typography.font(.subheadline, weight: .bold))
                    .foregroundStyle(Theme.ink)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.subInk)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Capsule().fill(Theme.card))
            .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityHint(L10n.breakdownHint)
        .accessibilityIdentifier("rule_capsule")
    }
}
