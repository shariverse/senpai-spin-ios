import CoreTransferable
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// 共有画像（SPEC §9.1）。1080 × 1350 px（4:5）に、お題の見出し・当たった人・止まった盤面・ルールの 1 文・
/// 立場ごとの 1 人あたりの %・アプリ名を描く。画面のスクリーンショットではなく描き直し、外観のモードによらずライトの配色にする
/// （`ShareImageRenderer` が `colorScheme` を `.light` にして焼く）。寸法は pt で、`scale = 1` で焼くので 1 pt = 1 px。
struct ShareCardView: View {
    static let size = CGSize(width: 1080, height: 1350)
    /// 盤面の直径。
    static let wheelSide: CGFloat = 600

    let roster: Roster
    let outcome: SpinOutcome
    /// 止まったときの累積回転角（画面の盤面と同じ）。
    let rotation: Double
    @Environment(\.wheelTheme) private var wheelTheme

    var body: some View {
        let entries = roster.entries
        VStack(spacing: 0) {
            Text(L10n.appName)
                .font(Theme.Typography.fixed(size: 40, weight: .black))
                .foregroundStyle(Theme.ink)
            Text(L10n.tagline)
                .font(Theme.Typography.fixed(size: 24))
                .foregroundStyle(Theme.subInk)
                .padding(.top, 4)

            Spacer(minLength: 20)

            Text(roster.task.isEmpty ? L10n.resultDecided : L10n.resultTaskHeading(roster.task))
                .font(Theme.Typography.fixed(size: 46, weight: .black))
                .foregroundStyle(Theme.shuText)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(outcome.label)
                .font(Theme.Typography.fixed(size: 80, weight: .black))
                .foregroundStyle(Theme.onTier)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, 56)
                .padding(.vertical, 12)
                .background(Capsule().fill(Theme.tierColor(rank: outcome.tierRank, theme: wheelTheme)))
                .overlay(alignment: .topTrailing) {
                    ResultStamp(size: 110, animated: false)
                        .offset(x: 62, y: -36)
                }
                .padding(.top, 8)

            Spacer(minLength: 20)

            ZStack(alignment: .top) {
                WheelFaceView(
                    entries: entries,
                    layout: SliceLayout(entries: entries),
                    side: Self.wheelSide,
                    highlight: outcome.index,
                    animated: false
                )
                .rotationEffect(.degrees(rotation))
                .shadow(color: Theme.wheelShadow, radius: 18, y: 10)
                WheelPointerView(width: 44, height: 52)
                    .offset(y: -10)
            }
            .frame(width: Self.wheelSide, height: Self.wheelSide)

            Spacer(minLength: 20)

            Text(L10n.ruleSentence(roster.ruleKind))
                .font(Theme.Typography.fixed(size: 30, weight: .bold))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 28)
                .padding(.vertical, 10)
                .background(Capsule().fill(Theme.card))
                .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 2))
            breakdown
                .padding(.top, 16)

            Spacer(minLength: 20)

            Text(L10n.shareHashtag)
                .font(Theme.Typography.fixed(size: 26, weight: .bold))
                .foregroundStyle(Theme.subInk)
        }
        .padding(.vertical, 60)
        .padding(.horizontal, 72)
        .frame(width: Self.size.width, height: Self.size.height)
        .background(Theme.paper)
    }

    /// 立場ごとの 1 人あたりの %（盤面にいる立場だけ。3 つずつ並べる）。
    private var breakdown: some View {
        let shares = roster.tierShares.filter { $0.headcount >= 1 }
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: min(max(shares.count, 1), 3)), spacing: 12) {
            ForEach(shares) { share in
                HStack(spacing: 8) {
                    Circle()
                        .fill(Theme.tierColor(rank: share.rank, theme: wheelTheme))
                        .frame(width: 20, height: 20)
                    Text(L10n.sharePerPerson(share.name, RuleBreakdownSheet.percent(share.perPerson)))
                        .font(Theme.Typography.fixed(size: 26))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
        }
    }
}

/// 共有画像を焼く。外観のモードによらずライトの配色で、端末の画面倍率に依らず 1080 × 1350 px の画像にする。
@MainActor
enum ShareImageRenderer {
    static func render(roster: Roster, outcome: SpinOutcome, rotation: Double, theme: WheelTheme = .standard) -> UIImage? {
        let renderer = ImageRenderer(
            content: ShareCardView(roster: roster, outcome: outcome, rotation: rotation)
                .environment(\.colorScheme, .light)
                .environment(\.wheelTheme, theme)
        )
        renderer.scale = 1
        renderer.isOpaque = true
        return renderer.uiImage
    }
}

/// 共有シートに渡す結果の画像（PNG）。共有シートが別のスレッドから書き出すので、MainActor に閉じ込めない。
nonisolated struct ShareImageFile: Transferable, Sendable {
    let image: UIImage

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { file in
            guard let data = file.image.pngData() else { throw ShareImageError.encodingFailed }
            return data
        }
    }
}

/// 共有シートに渡す項目（画像か本文）。画像は PNG、本文はプレーンテキストとして書き出し、項目ごとに書き出す形を 1 つだけにする。
nonisolated extension ShareItem: Transferable where Image == ShareImageFile {
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in
            guard case let .image(file) = item, let data = file.image.pngData() else {
                throw ShareImageError.encodingFailed
            }
            return data
        }
        .exportingCondition { item in
            if case .image = item { true } else { false }
        }
        ProxyRepresentation { item in
            if case let .text(text) = item { text } else { "" }
        }
        .exportingCondition { item in
            if case .text = item { true } else { false }
        }
    }
}

nonisolated enum ShareImageError: Error {
    /// `UIImage` を PNG にできなかった。
    case encodingFailed
}

#Preview {
    let roster = Roster(template: .senpaiKohai, tierNames: ["先輩", "同期", "後輩"], task: "幹事")
    ShareCardView(roster: roster, outcome: SpinOutcome(index: 0, entry: roster.entries[0]), rotation: 300)
        .scaleEffect(0.3)
        .frame(width: 324, height: 405)
}
