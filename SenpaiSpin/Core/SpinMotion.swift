import Foundation

/// 盤面が `from` から `to` へ `duration` 秒で `easing` に沿って回る動き。
/// 補間は `withAnimation` に任せていて途中の角度は observable でないので、回転音・触覚の時刻や速さに連動する演出は、
/// 開始からの経過時間でこの動きから角度と角速度を引く（盤面の補間と同じ曲線を使う）。
/// 止まり際の焦らし（区間をつなぐ動き）は入れないので、動きは常に区間 1 つ（SPEC §5.4）。
struct SpinMotion: Hashable, Sendable {
    /// 回り始めの累積回転角（度）。
    var from: Double
    /// 止まる累積回転角（度）。`to < from` なら反時計回り。
    var to: Double
    /// 補間の長さ（秒）。
    var duration: TimeInterval
    /// 補間の曲線。`Theme.spinAnimation(_:)` に渡すものと同じ。
    var easing: CubicBezierCurve

    /// まだ回していないときの動き。回らない。
    static let idle = SpinMotion(from: 0, to: 0, duration: Config.spinDuration, easing: Config.spinEasing)

    /// 完了の保険のタイマーの長さ（秒）。長さの `Config.spinFallbackMargin` 秒後。
    var fallback: TimeInterval { duration + Config.spinFallbackMargin }

    /// 開始から `elapsed` 秒後の累積回転角（度）。始まる前（0 未満）は `from`、長さを過ぎたら `to` で止める。
    func angle(at elapsed: TimeInterval) -> Double {
        guard duration > 0 else { return to }
        if elapsed <= 0 { return from }
        if elapsed >= duration { return to }
        return from + (to - from) * easing.progress(atTime: elapsed / duration)
    }

    /// 開始から `elapsed` 秒後の角速度（度/秒、累積回転角が増える向き＝画面上の時計回りが正）。
    /// 始まる前（0 未満）と長さを過ぎたあとは 0（止まっている）。0...duration の中は曲線の傾き × 平均の速さ。
    func angularVelocity(at elapsed: TimeInterval) -> Double {
        guard duration > 0, elapsed >= 0, elapsed <= duration else { return 0 }
        return (to - from) / duration * easing.slope(atTime: elapsed / duration)
    }

    /// 針が盤面 `layout` のスライスの境目を越える時刻（開始からの秒）を昇順で返す。回転音・触覚の刻みに使う。
    /// 境目を越える回転角（`SliceLayout.crossingRotations`）を、曲線の逆関数で時刻に直す。
    /// 直前に残した時刻から `minInterval` 未満しか離れていないものは間引く（序盤は速くて境目が密なので間引かれ、終盤は減速に合わせて間隔が開く）。
    func boundaryCrossings(layout: SliceLayout, minInterval: TimeInterval) -> [TimeInterval] {
        guard to != from, duration > 0 else { return [] }
        var times: [TimeInterval] = []
        var lastKept = -Double.infinity
        for rotation in layout.crossingRotations(from: from, to: to) {
            let progress = (rotation - from) / (to - from)
            let time = easing.time(atProgress: progress) * duration
            guard time - lastKept >= minInterval else { continue }
            times.append(time)
            lastKept = time
        }
        return times
    }
}
