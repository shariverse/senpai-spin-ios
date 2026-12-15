import CoreGraphics
import Foundation

/// ドラッグ中に盤面を指に追従させる角度の計算（前身のアプリから移したもの）。フリックの角速度（`FlickSpin`）と同じ角度の測り方を使う。
enum WheelDrag {
    /// 指が `from` から `to` へ動いたとき、盤面中心 `center` のまわりに盤面を回す角度（度、画面上の時計回りが正）。
    /// 中心から `Config.flickDeadZoneRadius` 未満のところは角度が定まらないので、区間がそこに掛かれば 0（盤面は動かさない）。
    static func rotationDelta(from: CGPoint, to: CGPoint, center: CGPoint) -> Double {
        guard distance(from: center, toSegment: from, to) >= Config.flickDeadZoneRadius else { return 0 }
        return normalized(angle(of: to, around: center) - angle(of: from, around: center))
    }

    /// 一辺 `side`（pt）の盤面の中心 `center` に対して、触れ始めた点 `point` がドラッグとフリックを受ける円の内側か。
    /// 円はスライスの円（縁の外・針の先は含めない）。判定は触れ始めの位置だけで、内側で始めたドラッグは指が外へ出ても続く。
    static func contains(_ point: CGPoint, center: CGPoint, side: Double) -> Bool {
        let radius = hitRadius(side: side)
        return radius > 0 && distance(from: center, to: point) <= radius
    }

    /// 一辺 `side`（pt）の盤面で、ドラッグとフリックを受ける円の半径（スライスの円の半径）。
    static func hitRadius(side: Double) -> Double {
        max(side / 2 - Double(Theme.Layout.wheelInset) * side / WheelLabel.referenceDiameter, 0)
    }

    /// 盤面の累積角が `from` から `to` へ動いたときに、針が盤面 `layout` のスライスの境目を越えた数（向きに依らず 0 以上）。
    /// 境目は重みで不等間隔なので、`SliceLayout.crossingRotations` で数える。
    static func boundaryCrossings(from: Double, to: Double, layout: SliceLayout) -> Int {
        layout.crossingRotations(from: from, to: to).count
    }

    /// ドラッグ中に境目を越えたときの回転音と触覚の間引き。スピン中と同じ最短間隔より詰まったものは鳴らさない。
    struct FeedbackThrottle {
        private var lastClick = -Double.infinity
        private var lastHaptic = -Double.infinity

        /// 時刻 `time`（秒）に境目を越えた。回転音と触覚をそれぞれ鳴らすかを返す。
        mutating func cross(at time: TimeInterval) -> (click: Bool, haptic: Bool) {
            let click = time - lastClick >= Config.clickMinInterval
            let haptic = time - lastHaptic >= Config.hapticMinInterval
            if click { lastClick = time }
            if haptic { lastHaptic = time }
            return (click, haptic)
        }
    }

    /// 中心から見た向き（度）。SwiftUI は y 軸が下向きなので、値が増える向きが画面上の時計回りになる。
    static func angle(of point: CGPoint, around center: CGPoint) -> Double {
        atan2(Double(point.y - center.y), Double(point.x - center.x)) * 180 / .pi
    }

    /// 隣り合う 2 点の角度差を -180〜180 度に収める。±180 度をまたいでも 1 周分跳ねないようにする。
    static func normalized(_ delta: Double) -> Double {
        var value = delta.truncatingRemainder(dividingBy: 360)
        if value > 180 { value -= 360 }
        if value <= -180 { value += 360 }
        return value
    }

    static func distance(from start: CGPoint, to end: CGPoint) -> Double {
        hypot(Double(end.x - start.x), Double(end.y - start.y))
    }

    /// 点 `point` から `start`〜`end` の線分までの最短距離。
    static func distance(from point: CGPoint, toSegment start: CGPoint, _ end: CGPoint) -> Double {
        let deltaX = Double(end.x - start.x)
        let deltaY = Double(end.y - start.y)
        let lengthSquared = deltaX * deltaX + deltaY * deltaY
        guard lengthSquared > 0 else { return distance(from: point, to: start) }
        let along = (Double(point.x - start.x) * deltaX + Double(point.y - start.y) * deltaY) / lengthSquared
        let clamped = min(max(along, 0), 1)
        return distance(from: point, to: CGPoint(x: Double(start.x) + clamped * deltaX, y: Double(start.y) + clamped * deltaY))
    }
}

/// 盤面のフリックの解釈（前身のアプリから移したもの）。指を離す直前の動きから角速度を出し、周回数と向きに写す。
/// 止まる位置には関与しない（`RouletteMath.draw` に周回数と向きとして渡すだけ）。
enum FlickSpin {
    /// ドラッグ中の指の位置と時刻。
    struct Sample: Equatable {
        var time: TimeInterval
        var location: CGPoint
    }

    /// フリックで始めるスピンの周回数と向き。
    struct Spin: Equatable {
        var fullSpins: Int
        var direction: SpinDirection
    }

    /// 指を離す直前 `Config.flickSampleWindow` 秒に、盤面中心 `center` のまわりを回った角度から求めた角速度（度/秒、時計回りが正）。
    /// 離した瞬間の `DragGesture.Value.velocity` は揺れが大きいので使わない。
    static func angularVelocity(samples: [Sample], center: CGPoint) -> Double {
        guard let releaseTime = samples.last?.time else { return 0 }
        let recent = samples.filter { $0.time >= releaseTime - Config.flickSampleWindow }
        guard let first = recent.first, releaseTime > first.time else { return 0 }
        var swept = 0.0
        for (from, to) in zip(recent, recent.dropFirst()) {
            swept += WheelDrag.rotationDelta(from: from.location, to: to.location, center: center)
        }
        return swept / (releaseTime - first.time)
    }

    /// 角速度（度/秒）を周回数と向きに写す。閾値（`Config.flickMinAngularVelocity`）未満なら nil（スピンを始めない）。
    /// 閾値で最小、`flickMaxAngularVelocity` 以上で最大の周回数（`Config.fullSpinRange`）。
    static func spin(angularVelocity: Double) -> Spin? {
        let speed = abs(angularVelocity)
        let low = Config.flickMinAngularVelocity
        guard speed >= low else { return nil }
        let range = Config.fullSpinRange
        let ratio = min((speed - low) / (Config.flickMaxAngularVelocity - low), 1)
        let fullSpins = range.lowerBound + Int((ratio * Double(range.count - 1)).rounded())
        return Spin(fullSpins: fullSpins, direction: angularVelocity > 0 ? .clockwise : .counterclockwise)
    }

    /// フリックで始めるスピンの曲線。指を離した瞬間の角速度と盤面の初速がつながるよう、`base` の始点の傾きだけを変える
    /// （長さと終わりの形は同じなので、止まる位置・止まるまでの時間は変わらない）。`distance` は回る角度（正）。
    static func easing(
        angularVelocity: Double, distance: Double, duration: TimeInterval, base: CubicBezierCurve = Config.spinEasing
    ) -> CubicBezierCurve {
        guard distance > 0, duration > 0, base.x1 > 0 else { return base }
        let slope = abs(angularVelocity) * duration / distance
        let y1 = min(max(slope * base.x1, 0), 1)
        return CubicBezierCurve(base.x1, y1, base.x2, base.y2)
    }
}

/// 勢いの足りないフリックで指を離したあと、盤面が少しだけ惰性で回って止まる動き（前身のアプリから移したもの）。抽選はしない。
enum FlickCoast {
    /// 2 次の ease-out を 3 次ベジェに上げた曲線。初速は平均の速さの 2 倍で、終点で 0 になる（等減速）。
    static let easing = CubicBezierCurve(1.0 / 3, 2.0 / 3, 2.0 / 3, 1)

    /// 指を離した瞬間の角速度（度/秒、時計回りが正）から、累積回転角 `from` から始める惰性の動きを決める。
    /// 回る角度は角速度 × `Config.flickCoastFactor` を `Config.flickCoastMaxAngle` で抑えたもの、時間は初速が離した角速度になる長さ。
    /// 回る角度が `Config.flickCoastMinAngle` 未満なら nil（惰性を付けない）。
    static func coast(from: Double, angularVelocity: Double) -> SpinMotion? {
        let speed = abs(angularVelocity)
        let distance = min(speed * Config.flickCoastFactor, Config.flickCoastMaxAngle)
        guard distance >= Config.flickCoastMinAngle, speed > 0 else { return nil }
        let signed = angularVelocity > 0 ? distance : -distance
        return SpinMotion(from: from, to: from + signed, duration: 2 * distance / speed, easing: easing)
    }
}
