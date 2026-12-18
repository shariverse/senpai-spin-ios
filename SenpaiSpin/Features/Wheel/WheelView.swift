import SwiftUI

/// 指で盤面を回すときの受け口（SPEC §5.2）。`interactive` が false の間（回っている間）は指の動きを使わない。
struct WheelDragHandlers {
    var interactive: Bool
    /// 盤面の円の内側で触れ始めた（惰性で回っていれば止める）。
    var onGrab: () -> Void
    /// 指が中心のまわりを `delta` 度回った（画面上の時計回りが正）。
    var onChanged: (Double) -> Void
    /// 指を離した。指を離す直前の角速度（度/秒）。
    var onEnded: (Double) -> Void
}

/// 盤面と 12 時の針。盤面は `rotation`（累積の回転角、時計回りが正）だけ回し、針は回さない。
/// 枠は正方形で、幅いっぱい（`Theme.Layout.wheelMaxDiameter` まで）に描く。
/// `drag` を渡すと、盤面の円の内側で触れ始めたドラッグを受ける（縁の外・針の先はスクロールに渡す）。
struct WheelView: View {
    let entries: [WheelEntry]
    let layout: SliceLayout
    let rotation: Double
    /// 回転の動き。回転の値の変化は外側のトランザクションに依らずこの動きで補間する
    /// （名前の入力中に回し始めるとキーボードが閉じ、その変化の更新に巻き込まれて補間が落ちることがあるため）。
    var motion = SpinMotion.idle
    /// 止まったスライスの添字。nil なら強調しない。
    var highlight: Int?
    /// 回転と強調の変化を補間するか（「視差効果を減らす」では false）。
    var animated = true
    var drag: WheelDragHandlers?

    @State private var samples: [FlickSpin.Sample] = []
    @State private var lastLocation: CGPoint?
    @State private var dragging = false

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            ZStack(alignment: .top) {
                WheelFaceView(entries: entries, layout: layout, side: side, highlight: highlight, animated: animated)
                    .rotationEffect(.degrees(rotation))
                    .animation(animated ? Theme.spinAnimation(motion) : nil, value: rotation)
                    .shadow(color: Theme.wheelShadow, radius: 10, y: 6)
                WheelPointerView()
                    .offset(y: -Theme.Layout.pointerHeight * 0.18)
            }
            .frame(width: side, height: side)
            .contentShape(Circle().scale(WheelDrag.hitRadius(side: Double(side)) * 2 / Double(max(side, 1))))
            .gesture(dragGesture(side: side), including: drag == nil ? .none : .all)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.wheelAccessibilityLabel(entries.count))
    }
}

extension WheelView {
    /// 盤面のドラッグ。円の内側で触れ始めたときだけ追従し、離したら直前の角速度を渡す。
    private func dragGesture(side: CGFloat) -> some Gesture {
        let center = CGPoint(x: side / 2, y: side / 2)
        return DragGesture(minimumDistance: 2, coordinateSpace: .local)
            .onChanged { value in
                guard let drag, drag.interactive else { return }
                if !dragging {
                    guard WheelDrag.contains(value.startLocation, center: center, side: Double(side)) else { return }
                    dragging = true
                    samples = []
                    lastLocation = value.startLocation
                    drag.onGrab()
                }
                let delta = WheelDrag.rotationDelta(from: lastLocation ?? value.startLocation, to: value.location, center: center)
                lastLocation = value.location
                record(value)
                if delta != 0 { drag.onChanged(delta) }
            }
            .onEnded { value in
                guard dragging else { return }
                dragging = false
                record(value)
                let velocity = FlickSpin.angularVelocity(samples: samples, center: center)
                samples = []
                lastLocation = nil
                drag?.onEnded(velocity)
            }
    }

    /// 指の位置を記録する（フリックの角速度に使うのは直近の `Config.flickSampleWindow` 秒だけ）。
    private func record(_ value: DragGesture.Value) {
        let time = value.time.timeIntervalSinceReferenceDate
        samples.append(FlickSpin.Sample(time: time, location: value.location))
        samples.removeAll { $0.time < time - Config.flickSampleWindow * 2 }
    }
}

/// 盤面の面（縁・スライス・ラベル・ハブ・止まったスライスの強調）。回転は親が掛ける。
/// スライスの角度は `layout`（重みに比例）から引き、等分を前提にしない。色は立場の色で、同じ立場の中で交互に明るくする（SPEC §4）。
struct WheelFaceView: View {
    let entries: [WheelEntry]
    let layout: SliceLayout
    let side: CGFloat
    var highlight: Int?
    var animated = true
    @Environment(\.wheelTheme) private var wheelTheme

    var body: some View {
        let scale = side / CGFloat(WheelLabel.referenceDiameter)
        let radius = side / 2 - Theme.Layout.wheelInset * scale
        let indicesInTier = entries.indicesInTier

        ZStack {
            Circle()
                .fill(Theme.wheelRim)
                .frame(width: (radius + 9 * scale) * 2, height: (radius + 9 * scale) * 2)

            if entries.count == 1 {
                Circle()
                    .fill(Theme.tierColor(rank: entries[0].tierRank, theme: wheelTheme))
                    .frame(width: radius * 2, height: radius * 2)
                Text(entries[0].label)
                    .font(Theme.Typography.fixed(size: WheelLabel.soloFontSize(diameter: side), weight: .bold))
                    .foregroundStyle(Theme.onTier)
                    .lineLimit(1)
                    .frame(maxWidth: radius * 1.2)
            } else if entries.isEmpty {
                Circle()
                    .fill(Theme.line)
                    .frame(width: radius * 2, height: radius * 2)
            } else {
                ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                    slice(
                        index: index,
                        entry: entry,
                        indexInTier: indicesInTier[index],
                        radius: radius,
                        scale: scale
                    )
                }
            }

            Circle()
                .fill(Theme.wheelSeparator)
                .overlay(Circle().strokeBorder(Theme.wheelRim, lineWidth: 3 * scale))
                .frame(width: 34 * scale, height: 34 * scale)
                .zIndex(2)
            Circle()
                .fill(Theme.shu)
                .frame(width: 10 * scale, height: 10 * scale)
                .zIndex(2)
        }
        .frame(width: side, height: side)
    }

    private func slice(index: Int, entry: WheelEntry, indexInTier: Int, radius: CGFloat, scale: CGFloat) -> some View {
        let start = layout.startAngle(at: index)
        let end = layout.endAngle(at: index)
        let mid = layout.midAngle(at: index)
        let shape = SliceShape(startAngle: start, endAngle: end, radius: radius)
        let highlighted = index == highlight
        let dimmed = highlight != nil && !highlighted
        let placement = WheelLabel.placement(sweep: end - start, radius: Double(radius), diameter: Double(side))

        return ZStack {
            shape.fill(Theme.sliceColor(rank: entry.tierRank, indexInTier: indexInTier, theme: wheelTheme))
            shape.stroke(Theme.wheelSeparator, style: StrokeStyle(lineWidth: 1.5 * scale, lineJoin: .round))
            if let placement {
                Text(entry.label)
                    .font(Theme.Typography.fixed(size: placement.fontSize, weight: .bold))
                    .foregroundStyle(Theme.onTier)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(width: placement.length)
                    // 左半分はそのまま回すと文字が上下逆さまになるため 180 度返す
                    .rotationEffect(.degrees(WheelLabel.rotation(midAngle: mid)))
                    .position(polar(angle: mid, radius: placement.centerRadius))
            }
        }
        // 止まったスライス以外に地の色を重ねて沈める
        .overlay(shape.fill(Theme.sliceDim).opacity(dimmed ? 1 : 0))
        // 止まったスライスは縁取りして少し前に出す
        .overlay(
            shape.stroke(Theme.stopOutline, style: StrokeStyle(lineWidth: Theme.stopOutlineWidth * scale, lineJoin: .round))
                .opacity(highlighted ? 1 : 0)
        )
        .scaleEffect(highlighted ? Theme.stopHoldScale : 1)
        .zIndex(highlighted ? 1 : 0)
        .animation(animated ? Theme.stopHighlightAnimation : nil, value: highlighted)
        .animation(animated ? Theme.stopHighlightAnimation : nil, value: dimmed)
    }

    /// 盤面の角度 `angle`（度、12 時が 0 度・時計回り）・中心からの距離 `radius` の点（枠の座標）。
    private func polar(angle: Double, radius: Double) -> CGPoint {
        let radians = (angle - 90) * .pi / 180
        return CGPoint(x: side / 2 + radius * cos(radians), y: side / 2 + radius * sin(radians))
    }
}

/// `startAngle` 度から `endAngle` 度までの扇（12 時が 0 度・時計回り）。中心は枠の中央。
/// 角度は補間できるので、前回の人を当たりにくくしたときなどに、広さの変化をなめらかに見せられる。
struct SliceShape: Shape {
    var startAngle: Double
    var endAngle: Double
    let radius: CGFloat

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(startAngle, endAngle) }
        set {
            startAngle = newValue.first
            endAngle = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        var path = Path()
        path.move(to: center)
        // SwiftUI は y 軸が下向きなので、clockwise: false で画面上は時計回りになる
        path.addArc(
            center: center,
            radius: radius,
            startAngle: .degrees(startAngle - 90),
            endAngle: .degrees(endAngle - 90),
            clockwise: false
        )
        path.closeSubpath()
        return path
    }
}

/// 12 時の針。朱色の下向きの三角で、縁の暗い色の上でも見えるよう白い縁を付ける。
struct WheelPointerView: View {
    var width = Theme.Layout.pointerWidth
    var height = Theme.Layout.pointerHeight

    var body: some View {
        PointerShape()
            .fill(Theme.shu)
            .overlay(PointerShape().stroke(Theme.wheelSeparator, style: StrokeStyle(lineWidth: 2.5, lineJoin: .round)))
            .frame(width: width, height: height)
            .shadow(color: Theme.pointerShadow, radius: 3, y: 2)
    }
}

/// 下向きの三角（上の辺の角を少し丸めた形）。
private struct PointerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

#Preview("先輩・後輩") {
    let roster = Roster(template: .senpaiKohai, tierNames: ["先輩", "同期", "後輩"])
    WheelView(entries: roster.entries, layout: SliceLayout(entries: roster.entries), rotation: 0)
        .padding(24)
        .background(Theme.paper)
}

#Preview("24 人・がっつり") {
    let tiers = (1...6).map { Tier(name: "段\($0)") }
    let members = (0..<24).map { Member(name: "メンバー\($0 + 1)", tierID: tiers[$0 % 6].id) }
    let roster = Roster(tiers: tiers, members: members, rule: WeightRule(strength: .strong))
    WheelView(entries: roster.entries, layout: SliceLayout(entries: roster.entries), rotation: 0, highlight: 3)
        .padding(24)
        .background(Theme.paper)
}
