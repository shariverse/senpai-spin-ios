import SwiftUI

/// 結果が出た瞬間の紙吹雪（SPEC §5.3）。`start` から `Confetti.duration` 秒、盤面の上から舞わせる。色は今のテーマの立場の色。
/// 粒は `Confetti` の閉じた式で決まり、`TimelineView` で毎フレーム描く。触れた操作は受けず、読み上げからも外す。
struct ConfettiView: View {
    let start: Date
    let seed: UInt64
    @Environment(\.wheelTheme) private var wheelTheme

    var body: some View {
        let pieces = Confetti.pieces(seed: seed, colors: wheelTheme.paints.count)
        TimelineView(.animation) { context in
            let elapsed = context.date.timeIntervalSince(start)
            Canvas { canvas, size in
                for piece in pieces {
                    guard let state = Confetti.state(of: piece, at: elapsed) else { continue }
                    var layer = canvas
                    layer.opacity = state.opacity
                    layer.translateBy(x: state.x * size.width, y: state.y * size.height)
                    layer.rotate(by: .degrees(state.rotation))
                    let height = piece.size * piece.aspect
                    let rect = CGRect(x: -piece.size / 2, y: -height / 2, width: piece.size, height: height)
                    let color = Theme.tierColor(rank: piece.colorIndex, theme: wheelTheme)
                    layer.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(color))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 結果の帯に押す朱色の「決定」のはんこ。大きく出て押し付けるように止まる（`animated` が false なら動かさずに出す）。
struct ResultStamp: View {
    var size: CGFloat = 52
    var animated = true
    @State private var pressed = false

    var body: some View {
        Text(L10n.stamp)
            .font(Theme.Typography.fixed(size: size * 0.3, weight: .black))
            .foregroundStyle(Theme.shu)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(size * 0.12)
            .frame(width: size, height: size)
            .background(Circle().fill(Theme.wheelSeparator.opacity(0.94)))
            .overlay(Circle().strokeBorder(Theme.shu, lineWidth: size * 0.06))
            .overlay(Circle().inset(by: size * 0.12).strokeBorder(Theme.shu, lineWidth: size * 0.02))
            .rotationEffect(.degrees(-14))
            .scaleEffect(pressed ? 1 : 1.8)
            .opacity(pressed ? 1 : 0)
            .onAppear {
                guard animated else {
                    pressed = true
                    return
                }
                withAnimation(.spring(duration: 0.35, bounce: 0.45).delay(0.15)) { pressed = true }
            }
            .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: 40) {
        ResultStamp(animated: false)
        ConfettiView(start: .now, seed: 1)
            .frame(width: 300, height: 300)
    }
    .padding()
    .background(Theme.paper)
}
