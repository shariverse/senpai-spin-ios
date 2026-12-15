import SwiftUI
import UIKit

/// ホーム画面。先頭に題名・盤面・結果・スピンのボタン、その下に立場ごとのメンバーの欄を並べる。
/// `List` にして、行のスワイプでの削除・キーボードの扱いを標準のまま使う。
struct HomeScreen: View {
    @Bindable var model: HomeModel
    @Bindable var groups: GroupsModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.wheelTheme) private var wheelTheme
    @State private var showingTierEditor = false
    @State private var pendingTemplate: RosterTemplate?
    @State private var showingBreakdown = false
    @State private var showingNextTask = false
    @State private var showingSettings = false
    @State private var showingGroups = false
    /// 結果の共有画像。結果が出て止まったら焼き、次のスピン・編集で捨てる。
    @State private var shareImage: UIImage?
    /// 共有動画を作っている間の進み具合（0...1）。作っていなければ nil。
    @State private var videoProgress: Double?
    @State private var videoFailed = false
    /// 指で回している分の角度。離したらモデルの回転角に取り込んで 0 に戻す。
    @State private var dragRotation: Double = 0
    @State private var sound = SpinSoundPlayer()
    @AppStorage(Config.soundEnabledKey) private var soundEnabled = true
    @AppStorage(Config.hapticsEnabledKey) private var hapticsEnabled = true
    @AppStorage(Config.effectsEnabledKey) private var effectsEnabled = true
    /// 紙吹雪を始めた時刻と種。結果が出たら入れ、`Confetti.duration` 秒で消す。
    @State private var confettiStart: Date?
    @State private var confettiSeed: UInt64 = 0

    var body: some View {
        // バーには題名を出さない（先頭の見出しに出す）。スクロールした内容がステータスバーの下に透けないよう、バーの縁の効果を使う
        NavigationStack {
            list
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(L10n.groups, systemImage: "person.2.crop.square.stack") { showingGroups = true }
                            .disabled(model.spinning)
                            .accessibilityIdentifier("groups_button")
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(L10n.settings, systemImage: "gearshape") { showingSettings = true }
                            .disabled(model.spinning)
                            .accessibilityIdentifier("settings_button")
                    }
                }
        }
        .sheet(isPresented: $showingSettings) {
            SettingsSheet()
        }
        .sheet(isPresented: $showingGroups) {
            GroupsSheet(groups: groups, current: model.roster) { group in
                model.load(group)
            }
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
                    rotation: model.rotation + dragRotation,
                    motion: model.motion,
                    highlight: model.spinning || model.highlightDismissed ? nil : model.outcome?.index,
                    animated: !reduceMotion,
                    drag: WheelDragHandlers(
                        interactive: !model.spinning,
                        onGrab: grabWheel,
                        onChanged: dragWheel,
                        onEnded: releaseWheel
                    )
                )
                .frame(maxWidth: Theme.Layout.wheelMaxDiameter)
                .overlay {
                    if let confettiStart {
                        ConfettiView(start: confettiStart, seed: confettiSeed)
                            .id(confettiStart)
                    }
                }
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("wheel")
                ResultLine(
                    heading: resultHeading,
                    outcome: model.spinning ? nil : model.outcome,
                    spinCount: model.spinCount,
                    reduceMotion: reduceMotion,
                    showsStamp: effectsEnabled
                )
                spinButton
                if showsAfterResult {
                    ResultActions(
                        shareText: model.outcome.map {
                            L10n.shareText(task: model.roster.task, label: $0.label, rule: model.roster.ruleKind)
                        },
                        shareImage: shareImage,
                        videoProgress: videoProgress,
                        onShareVideo: model.outcome == nil ? nil : { shareVideo() },
                        canExclude: model.outcome != nil && model.entries.count > Config.minMembers,
                        canRestore: !model.roster.excluded.isEmpty || !model.decisions.isEmpty,
                        onExclude: { showingNextTask = true },
                        onRestoreAll: { model.restoreAll() }
                    )
                }
                if model.decisions.count >= 2 && !model.spinning {
                    DecisionsCard(decisions: model.decisions)
                }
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
        .sheet(isPresented: $showingNextTask) {
            NextTaskSheet(
                winner: model.outcome?.label ?? "",
                usedTasks: model.decisions.map(\.task)
            ) { task in
                model.excludeWinner(nextTask: task)
                spin()
            }
            .presentationDetents([.medium])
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
            // 決まり音は「視差効果を減らす」でも鳴らす（回転音と触覚の刻みは鳴らさない）
            if soundEnabled { sound.playChime() }
            if effectsEnabled && !reduceMotion {
                confettiSeed = UInt64.random(in: 0...UInt64.max)
                confettiStart = .now
            }
            settleLastPicked()
        }
        // 触覚: 回し始めの手応え、境目ごとの刻み、止まったときの成功の手応え。設定で OFF にできる
        .sensoryFeedback(trigger: model.spinning) { _, spinning in
            hapticsEnabled && spinning ? .impact(weight: Config.hapticSpinStartWeight) : nil
        }
        .sensoryFeedback(trigger: model.boundaryTick) { _, _ in
            hapticsEnabled ? .selection : nil
        }
        // 指で動かしている間の境目は、スピン中の刻みより強く返す
        .sensoryFeedback(trigger: model.dragBoundaryTick) { _, _ in
            hapticsEnabled ? .impact(weight: Config.hapticDragBoundaryWeight) : nil
        }
        .sensoryFeedback(trigger: model.outcome) { _, outcome in
            hapticsEnabled && outcome != nil ? .success : nil
        }
        // 共有画像は結果が出て止まってから焼く（重い描画をスピンの回転・音・触覚に重ねない）。
        // 前回の人を縮めて盤面が変わったら焼き直す
        .task(id: ShareImageKey(
            outcome: model.spinning ? nil : model.outcome, roster: model.roster, rotation: model.resultRotation, theme: wheelTheme
        )) {
            shareImage = nil
            guard !model.spinning, let outcome = model.outcome else { return }
            try? await Task.sleep(for: .milliseconds(200))
            guard !Task.isCancelled else { return }
            shareImage = ShareImageRenderer.render(
                roster: model.roster, outcome: outcome, rotation: model.resultRotation, theme: wheelTheme
            )
        }
        .alert(L10n.shareVideoFailed, isPresented: $videoFailed) {
            Button(L10n.done, role: .cancel) {}
        }
        .task(id: confettiStart) {
            guard confettiStart != nil else { return }
            try? await Task.sleep(for: .seconds(Confetti.duration))
            confettiStart = nil
        }
        .onAppear { if soundEnabled { sound.prepare() } }
        .onDisappear { sound.stop() }
    }

    /// 結果のあとの操作を出すか（結果が出ている・外した人か決まったことがある。回っている間は出さない）。
    private var showsAfterResult: Bool {
        !model.spinning && (model.outcome != nil || !model.roster.excluded.isEmpty || !model.decisions.isEmpty)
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
            Button { spin() } label: {
                Text(spinTitle)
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
                Text(model.roster.excluded.isEmpty ? L10n.needMoreMembers : L10n.remainingOne)
                    .font(Theme.Typography.font(.footnote))
                    .foregroundStyle(Theme.subInk)
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// スピンのボタンの文字。回っている間は「回転中…」、結果が出ていれば「もう1回」。
    private var spinTitle: String {
        if model.spinning { return L10n.spinning }
        return model.outcome == nil ? L10n.spin : L10n.spinAgain
    }
}

// MARK: - 操作（スピン・指で回す・前回の人の反映・動画）

extension HomeScreen {
    private func spin(fullSpins: Int? = nil, direction: SpinDirection = .clockwise, releaseVelocity: Double? = nil) {
        // 名前の入力中ならキーボードを閉じてから回す（盤面の回転は `WheelView` の `.animation` が補間するので、閉じる動きに巻き込まれない）
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        guard let next = model.beginSpin(
            reducedMotion: reduceMotion, fullSpins: fullSpins, direction: direction, releaseVelocity: releaseVelocity
        ) else { return }
        if soundEnabled { sound.play(at: model.clickTimes) }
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

    /// 補間しないトランザクション（指の動きと、惰性を止めるとき。盤面の `.animation` を効かせない）。
    private var immediate: Transaction {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        return transaction
    }

    /// 盤面に触れ始めた。惰性で回っていたら、その場で止めて回転音も止める。
    private func grabWheel() {
        withTransaction(immediate) {
            if model.stopCoast() != nil { sound.stop() }
        }
    }

    /// 指が回った分だけ盤面を追従させる。境目を越えたら回転音と触覚（間引く）。
    private func dragWheel(_ delta: Double) {
        let before = model.rotation + dragRotation
        withTransaction(immediate) { dragRotation += delta }
        let crossed = WheelDrag.boundaryCrossings(from: before, to: before + delta, layout: model.layout) > 0
        if crossed, model.crossDragBoundary(at: ProcessInfo.processInfo.systemUptime), soundEnabled {
            sound.playClick()
        }
    }

    /// 指を離した。勢いがあればその向き・強さでスピンし、足りなければ少しだけ惰性で回す（抽選しない）。
    private func releaseWheel(_ angularVelocity: Double) {
        withTransaction(immediate) {
            model.rotate(by: dragRotation)
            dragRotation = 0
        }
        if let flick = FlickSpin.spin(angularVelocity: angularVelocity) {
            spin(fullSpins: flick.fullSpins, direction: flick.direction, releaseVelocity: angularVelocity)
        } else if let target = model.beginCoast(angularVelocity: angularVelocity, reducedMotion: reduceMotion) {
            if soundEnabled { sound.play(at: model.clickTimes) }
            withAnimation(Theme.spinAnimation(model.motion)) {
                model.rotation = target
            } completion: {
                model.finishCoast()
            }
        }
    }

    /// 前回の人を当たりにくくする分を、止まったスライスを少し見せてから、スライスを縮める動きで反映する。
    /// 盤面の回転も同じ長さ・曲線で動くので、針は当たった人のスライスの中に残る。「視差効果を減らす」では待たずに反映する。
    private func settleLastPicked() {
        guard model.hasPendingLastPicked else { return }
        guard !reduceMotion else {
            model.applyPendingLastPicked()
            return
        }
        Task {
            try? await Task.sleep(for: .seconds(Config.lastPickedSettleDelay))
            let easing = Config.settleEasing
            withAnimation(.timingCurve(easing.x1, easing.y1, easing.x2, easing.y2, duration: Config.lastPickedSettleDuration)) {
                model.applyPendingLastPicked()
            }
        }
    }

    /// 共有動画を作って、できたら共有シートを開く（SPEC §9.2）。作っている間は進み具合をボタンに出す。
    private func shareVideo() {
        guard videoProgress == nil, !model.spinning, let outcome = model.outcome else { return }
        let roster = model.roster
        let rotation = model.resultRotation
        let distance = model.lastSpinDistance
        let text = L10n.shareText(task: roster.task, label: outcome.label, rule: roster.ruleKind)
        videoProgress = 0
        Task {
            defer { videoProgress = nil }
            do {
                let url = try await ShareVideoRenderer.render(
                    roster: roster, outcome: outcome, endRotation: rotation, spinDistance: distance, theme: wheelTheme
                ) { value in
                    if videoProgress != nil { videoProgress = value }
                }
                ActivityPresenter.present(items: [url, text])
            } catch {
                videoFailed = true
            }
        }
    }
}

#Preview {
    HomeScreen(model: HomeModel(roster: Roster(template: .senpaiKohai, tierNames: ["先輩", "同期", "後輩"])), groups: GroupsModel())
        .environment(ProStore(listensForUpdates: false))
}
