import Foundation

/// 重みに応じたスライスの境目（SPEC §4）。盤面は 12 時を 0 度、時計回り。スライス i は盤面の角度
/// [`boundaries[i]`, `boundaries[i + 1]`) を占め、角度の幅は 360° × 確率そのもの（広さを補正しない）。
///
/// 盤面の累積回転角 R のとき、針の下にある盤面の角度は (360 − R) mod 360。R が増えると（画面上の時計回り）
/// 針の下の角度は減るので、境目 b を越えるのは R ≡ −b (mod 360) のとき。
struct SliceLayout: Hashable, Sendable {
    /// 境目の角度（0 から 360 まで、スライスの数 + 1 個）。
    let boundaries: [Double]

    /// 重み（0 以下・NaN は 0 とみなす）から作る。重みの合計が 0 なら等分にする。
    init(weights: [Double]) {
        let clean = weights.map { $0.isFinite && $0 > 0 ? $0 : 0 }
        let total = clean.reduce(0, +)
        let shares = total > 0 ? clean.map { $0 / total } : clean.map { _ in 1 / Double(max(clean.count, 1)) }
        var angles: [Double] = [0]
        var sum = 0.0
        for share in shares {
            sum += share
            angles.append(min(sum * 360, 360))
        }
        if angles.count > 1 { angles[angles.count - 1] = 360 }
        boundaries = angles
    }

    init(entries: [WheelEntry]) {
        self.init(weights: entries.map(\.weight))
    }

    /// 等分の盤面。
    static func equal(count: Int) -> SliceLayout {
        SliceLayout(weights: Array(repeating: 1, count: max(count, 0)))
    }

    /// スライスの数。
    var count: Int { max(boundaries.count - 1, 0) }

    func startAngle(at index: Int) -> Double { boundaries[index] }
    func endAngle(at index: Int) -> Double { boundaries[index + 1] }
    func sweep(at index: Int) -> Double { boundaries[index + 1] - boundaries[index] }
    func midAngle(at index: Int) -> Double { (boundaries[index] + boundaries[index + 1]) / 2 }

    /// スライス `index` に止まる確率（0...1）。
    func probability(at index: Int) -> Double { sweep(at: index) / 360 }

    /// 盤面の角度 `angle`（度。範囲外は 360 で畳む）を含むスライスの添字。境目の上は後のスライス。
    func index(atWheelAngle angle: Double) -> Int {
        precondition(count >= 1)
        let wheelAngle = SliceLayout.positiveMod(angle)
        var low = 0
        var high = count - 1
        while low < high {
            let mid = (low + high + 1) / 2
            if boundaries[mid] <= wheelAngle {
                low = mid
            } else {
                high = mid - 1
            }
        }
        return low
    }

    /// 累積回転角 `rotation` のとき針の下にあるスライスの添字。
    func indexUnderPointer(rotation: Double) -> Int {
        index(atWheelAngle: SliceLayout.wheelAngleUnderPointer(rotation: rotation))
    }

    /// 累積回転角 `rotation` のとき針の下にある盤面の角度（0..<360）。
    static func wheelAngleUnderPointer(rotation: Double) -> Double {
        positiveMod(360 - positiveMod(rotation))
    }

    /// 累積回転角が `from` から `to` へ動くとき、針がスライスの境目を越える累積回転角を、動く順に返す。
    /// 時計回り（`to > from`）は (from, to] の中、反時計回り（`to < from`）は [to, from) の中の値。
    /// スライスが 1 つ以下なら境目は無いので空。
    func crossingRotations(from: Double, to: Double) -> [Double] {
        guard count > 1, to != from, from.isFinite, to.isFinite else { return [] }
        // 針の下の角度が境目 b になる回転角の、1 周の中での位置（0..<360）。境目 0 と 360 は同じ位置
        let offsets = Set(boundaries.dropLast().map { SliceLayout.positiveMod(-$0) }).sorted()
        let low = min(from, to)
        let high = max(from, to)
        var values: [Double] = []
        var cycle = (low / 360).rounded(.down) * 360
        while cycle <= high {
            for offset in offsets {
                let value = cycle + offset
                let inside = to > from ? (value > from && value <= to) : (value >= to && value < from)
                if inside { values.append(value) }
            }
            cycle += 360
        }
        return to > from ? values : values.reversed()
    }

    /// 抽選で選んだ盤面の角度 `angle`（スライス `index` の中）を、見た目の停止位置にする。
    /// 境目の線の上で止まって「どちらか分からない」と見えないよう、境目から `margin` 度（スライスの幅の 1/4 まで）だけ内側に寄せる。
    /// どのスライスに止まるかは `angle` で決まっていて、ここは見た目だけなので確率は変わらない。
    func visualStopAngle(for angle: Double, index: Int, margin: Double = SliceLayout.stopMargin) -> Double {
        let start = startAngle(at: index)
        let end = endAngle(at: index)
        let inset = min(margin, sweep(at: index) / 4)
        let wheelAngle = SliceLayout.positiveMod(angle)
        return min(max(wheelAngle, start + inset), end - inset)
    }

    /// 見た目の停止位置を境目から離す角度（度）。
    static let stopMargin = 1.5

    /// 盤面の広さが `self` から `next` に変わるとき（前回の人を当たりにくくした・人を外したなど）、針の下に
    /// 同じスライス（添字 `index`）の同じ割合の位置が来る累積回転角。止まった人と針が食い違って見えないようにする。
    /// 新しい位置は `next` のスライスの境目から `visualStopAngle` と同じだけ内側に寄せ、回転角は今の `rotation` から
    /// 近い向き（±180 度以内）に動かす。スライスの並び（添字）は変わらない前提。
    func rotationKeeping(index: Int, at rotation: Double, in next: SliceLayout) -> Double {
        guard (0..<count).contains(index), (0..<next.count).contains(index) else { return rotation }
        let angle = SliceLayout.wheelAngleUnderPointer(rotation: rotation)
        let offset = SliceLayout.positiveMod(angle - startAngle(at: index))
        let width = sweep(at: index)
        let fraction = width > 0 ? min(max(offset / width, 0), 1) : 0.5
        let target = next.visualStopAngle(
            for: next.startAngle(at: index) + fraction * next.sweep(at: index), index: index
        )
        // 針の下の角度は (360 − R) mod 360 なので、角度を Δ 動かすには回転角を −Δ 動かす
        var delta = SliceLayout.positiveMod(angle - target)
        if delta > 180 { delta -= 360 }
        return rotation + delta
    }

    static func positiveMod(_ value: Double) -> Double {
        let remainder = value.truncatingRemainder(dividingBy: 360)
        return remainder < 0 ? remainder + 360 : remainder
    }
}
