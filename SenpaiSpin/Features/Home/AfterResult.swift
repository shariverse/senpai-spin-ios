import SwiftUI
import UIKit

/// 結果のあとの操作（SPEC §6・§9）。「共有」「動画」「外して次を決める」と「みんなを戻す」。もう 1 回はスピンのボタンが「もう1回」になる。
struct ResultActions: View {
    /// 共有の本文（結果が出ているときだけ）。nil なら「共有」を出さない。
    var shareText: String?
    /// 共有の画像。焼けるまでは nil で、そのあいだは本文だけを共有する。
    var shareImage: UIImage?
    /// 動画を作っている間の進み具合（0...1）。作っていなければ nil。
    var videoProgress: Double?
    /// 「動画」を押したとき。nil なら「動画」を出さない。
    var onShareVideo: (() -> Void)?
    /// 外して次を決められるか（外したあとも 2 人以上が残る）。
    let canExclude: Bool
    /// 戻すものがあるか（外した人・決まったこと）。
    let canRestore: Bool
    let onExclude: () -> Void
    let onRestoreAll: () -> Void

    var body: some View {
        // 1 段目に共有（画像・動画）、2 段目に外して次を決める、3 段目にみんなを戻す（横に 3 つ並べると幅が足りず、文字が折り返される）
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                share
                video
            }
            exclude
            restore
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder private var share: some View {
        if let shareText {
            shareLink(text: shareText)
        }
    }

    @ViewBuilder private var video: some View {
        if let onShareVideo {
            Button(action: onShareVideo) {
                Group {
                    if let videoProgress {
                        let percent = videoProgress.formatted(.percent.precision(.fractionLength(0)))
                        Label(L10n.shareVideoMaking(percent), systemImage: "hourglass")
                    } else {
                        Label(L10n.shareVideo, systemImage: "video")
                    }
                }
                .font(Theme.Typography.font(.subheadline, weight: .bold))
                .foregroundStyle(Theme.shuText)
                .lineLimit(1)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Capsule().fill(Theme.card))
                .overlay(Capsule().strokeBorder(Theme.shu, lineWidth: 1.5))
            }
            .buttonStyle(.plain)
            .disabled(videoProgress != nil)
            .accessibilityIdentifier("share_video_button")
        }
    }

    @ViewBuilder private var exclude: some View {
        if canExclude {
            Button(action: onExclude) {
                Label(L10n.excludeAndNext, systemImage: "arrow.turn.down.right")
                    .font(Theme.Typography.font(.subheadline, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(Capsule().fill(Theme.card))
                    .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("exclude_and_next")
        }
    }

    @ViewBuilder private var restore: some View {
        if canRestore {
            Button(action: onRestoreAll) {
                Label(L10n.restoreAll, systemImage: "arrow.uturn.backward")
                    .font(Theme.Typography.font(.subheadline))
                    .foregroundStyle(Theme.shuText)
                    .lineLimit(1)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("restore_all")
        }
    }
}

extension ResultActions {
    /// 「共有」。画像があれば画像と本文を別々の項目として、無ければ本文だけを共有シートに渡す。
    @ViewBuilder
    private func shareLink(text: String) -> some View {
        if let shareImage {
            ShareLink(
                items: ShareItem.items(image: ShareImageFile(image: shareImage), text: text),
                preview: { _ in SharePreview(L10n.appName, image: Image(uiImage: shareImage)) },
                label: { shareLabel }
            )
            .buttonStyle(.plain)
            .accessibilityIdentifier("share_button")
        } else {
            ShareLink(item: text) {
                shareLabel
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("share_button")
        }
    }

    private var shareLabel: some View {
        Label(L10n.share, systemImage: "square.and.arrow.up")
            .font(Theme.Typography.font(.subheadline, weight: .bold))
            .foregroundStyle(Theme.onShu)
            .lineLimit(1)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(Capsule().fill(Theme.shu))
    }
}

/// 決まったことの一覧（お題と当たった人を、決まった順に）。2 つ以上決まったら結果の下に出す。
struct DecisionsCard: View {
    let decisions: [Decision]
    @Environment(\.wheelTheme) private var wheelTheme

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
                        .background(Capsule().fill(Theme.tierColor(rank: decision.tierRank, theme: wheelTheme)))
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
