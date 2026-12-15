import SwiftUI

/// ホーム画面。題名・盤面・結果・スピンのボタンを縦に並べる。
/// 参加者と立場の編集・お題・結果のあとの操作は、後の PR でこの画面に足す。
struct HomeScreen: View {
    @Bindable var model: HomeModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header
                WheelView(
                    entries: model.entries,
                    layout: model.layout,
                    rotation: model.rotation,
                    highlight: model.spinning ? nil : model.outcome?.index,
                    animated: !reduceMotion
                )
                .frame(maxWidth: Theme.Layout.wheelMaxDiameter)
                .accessibilityIdentifier("wheel")

                ResultLine(outcome: model.spinning ? nil : model.outcome, spinCount: model.spinCount, reduceMotion: reduceMotion)

                spinButton

                CopyrightNoticeView()
                    .padding(.top, 32)
            }
            .padding(.horizontal, Theme.Layout.screenPadding)
            .padding(.vertical, 16)
            .frame(maxWidth: Theme.Layout.contentMaxWidth)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Theme.paper)
        .onChange(of: model.outcome) { _, outcome in
            guard let outcome else { return }
            AccessibilityNotification.Announcement(L10n.resultAnnouncement(outcome.label)).post()
        }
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
    }

    private func spin() {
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

/// 結果の 1 行（「決定！」と、止まった人の名前を立場の色の帯で）。結果が無いときも同じ高さを取り、盤面とボタンが動かないようにする。
private struct ResultLine: View {
    let outcome: SpinOutcome?
    let spinCount: Int
    let reduceMotion: Bool

    var body: some View {
        ZStack {
            if let outcome {
                VStack(spacing: 6) {
                    Text(L10n.resultDecided)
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
        .frame(minHeight: 84)
        .animation(reduceMotion ? nil : Theme.revealAnimation, value: outcome)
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

#Preview {
    HomeScreen(model: HomeModel(roster: .starter(tierNames: ["先輩", "同期", "後輩"])))
}
