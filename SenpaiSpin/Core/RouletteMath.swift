import Foundation

/// 盤面を回す向き。画面上の時計回りが正（`rotation` が増える向き）で、反時計回りでは累積角が減る。
enum SpinDirection: Equatable, Sendable {
    case clockwise
    case counterclockwise
}

/// 抽選の結果。どのスライスに止まるかと、そこへ止まる累積回転角。
struct SpinDraw: Equatable, Sendable {
    /// 止まるスライスの添字（`SliceLayout` の並び）。
    let index: Int
    /// 抽選で選んだ盤面の角度（0..<360）。どのスライスかはこの角度で決まる。
    let drawnAngle: Double
    /// 止まる累積回転角。針の下の角度は、`drawnAngle` を境目から少し内側に寄せた見た目の停止位置。
    let rotation: Double
}

/// スピンの抽選と回転角の計算（SPEC §5.1）。
///
/// 止まる位置は、盤面全体（0〜360°）から一様な乱数で 1 点を選び、その位置にあるスライスを結果にする。
/// スライスの角度は確率そのものなので、広いスライスほどその割合で止まりやすい。項目を先に選ぶ方式は取らない。
enum RouletteMath {
    /// 抽選して、止まるスライスと累積回転角を返す。乱数は「盤面の角度 → 周回数」の順に引く。
    static func draw<G: RandomNumberGenerator>(
        current: Double,
        layout: SliceLayout,
        direction: SpinDirection = .clockwise,
        using rng: inout G
    ) -> SpinDraw {
        let angle = drawAngle(using: &rng)
        let fullSpins = Int.random(in: Config.fullSpinRange, using: &rng)
        return draw(current: current, layout: layout, angle: angle, fullSpins: fullSpins, direction: direction)
    }

    /// 周回数を外から与える版。フリックの強さを周回数にだけ反映するために使う。抽選の乱数は盤面の角度だけ引く。
    static func draw<G: RandomNumberGenerator>(
        current: Double,
        layout: SliceLayout,
        fullSpins: Int,
        direction: SpinDirection = .clockwise,
        using rng: inout G
    ) -> SpinDraw {
        draw(current: current, layout: layout, angle: drawAngle(using: &rng), fullSpins: fullSpins, direction: direction)
    }

    /// 盤面の角度 `angle` が抽選で出たとき、そのスライスに止まる累積回転角を決める。
    ///
    /// `direction` が反時計回りのときは累積角を減らす向きに決める。停止位置までの差分 `delta` を逆向きに測るだけで、
    /// 近すぎるとき 1 周足す処理と周回数の扱いは時計回りと同じ。
    static func draw(
        current: Double,
        layout: SliceLayout,
        angle: Double,
        fullSpins: Int,
        direction: SpinDirection = .clockwise
    ) -> SpinDraw {
        precondition(layout.count >= 1 && fullSpins >= 0)
        let drawnAngle = SliceLayout.positiveMod(angle)
        let index = layout.index(atWheelAngle: drawnAngle)
        let stopAngle = layout.visualStopAngle(for: drawnAngle, index: index)
        // 針の下に盤面の角度 stopAngle が来る回転角は (360 − stopAngle) mod 360
        let desiredMod = SliceLayout.positiveMod(360 - stopAngle)
        let currentMod = SliceLayout.positiveMod(current)
        var delta = switch direction {
        case .clockwise: SliceLayout.positiveMod(desiredMod - currentMod)
        case .counterclockwise: SliceLayout.positiveMod(currentMod - desiredMod)
        }
        // 止まる位置がほぼ同じだと回った感じが出ないので、1 周足す
        if delta < 10 { delta += 360 }

        let rotation = switch direction {
        case .clockwise: current + Double(fullSpins) * 360 + delta
        case .counterclockwise: current - Double(fullSpins) * 360 - delta
        }
        return SpinDraw(index: index, drawnAngle: drawnAngle, rotation: rotation)
    }

    /// 盤面全体（0..<360）から一様に 1 点を選ぶ。
    static func drawAngle<G: RandomNumberGenerator>(using rng: inout G) -> Double {
        Double.random(in: 0..<360, using: &rng)
    }
}
