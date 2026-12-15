import Foundation

/// 共有動画（SPEC §9.2）の時間割。30 fps で、止まった盤面を少し見せてから回し始め（`leadIn`）、
/// `Config.spinDuration` 秒で止まり、結果の帯を出して `hold` 秒見せる（合わせて約 7 秒）。
///
/// 動画の盤面は、画面で止まった状態（前回の人を縮めたあとの広さと角度）でぴったり止まるよう、止まった累積回転角 `endRotation` から
/// 回った分 `distance` だけさかのぼった角度から回す。曲線は画面のスピンと同じ（`Config.spinEasing`）。
struct ShareVideoTimeline: Equatable, Sendable {
    static let fps = 30
    /// 回し始めるまでの秒。
    static let leadIn: TimeInterval = 0.4
    /// 止まってから終わるまでの秒（結果の帯を見せる）。
    static let hold: TimeInterval = 2.1
    /// 結果の帯が現れる長さ（秒）。
    static let revealDuration: TimeInterval = 0.35

    let motion: SpinMotion

    /// `endRotation` で止まり、その前に `distance` 度回る動き。`distance` は 1 周未満なら 5 周にする（回って見えるように）。
    init(endRotation: Double, distance: Double) {
        let turns = abs(distance) >= 360 ? distance : 360 * 5
        motion = SpinMotion(
            from: endRotation - turns, to: endRotation, duration: Config.spinDuration, easing: Config.spinEasing
        )
    }

    /// 止まる時刻（秒）。
    var stopTime: TimeInterval { Self.leadIn + motion.duration }
    /// 動画の長さ（秒）。
    var duration: TimeInterval { stopTime + Self.hold }
    /// コマの数。
    var frameCount: Int { Int((duration * Double(Self.fps)).rounded(.up)) }

    /// `frame` 番目のコマの時刻（秒）。
    func time(ofFrame frame: Int) -> TimeInterval {
        Double(frame) / Double(Self.fps)
    }

    /// 時刻 `time` の累積回転角。回し始める前は始めの角度、止まったあとは `endRotation`。
    func rotation(at time: TimeInterval) -> Double {
        motion.angle(at: time - Self.leadIn)
    }

    /// 時刻 `time` に止まっているか（止まったスライスを強調し、結果の帯を出す）。
    func isStopped(at time: TimeInterval) -> Bool {
        time >= stopTime
    }

    /// 時刻 `time` の結果の帯の現れ具合（0...1。止まるまでは 0、止まってから `revealDuration` 秒で 1）。
    func revealProgress(at time: TimeInterval) -> Double {
        guard time >= stopTime else { return 0 }
        return min((time - stopTime) / Self.revealDuration, 1)
    }

    /// コマごとの値。書き出しはメインスレッドの外で動くので、先にここで求めて渡す。
    var frames: [ShareVideoFrame] {
        (0..<frameCount).map { frame in
            let time = time(ofFrame: frame)
            return ShareVideoFrame(
                time: time, rotation: rotation(at: time), stopped: isStopped(at: time), reveal: revealProgress(at: time)
            )
        }
    }

    /// 回転音を鳴らす時刻（動画の頭からの秒）。境目を越える時刻（`SpinMotion.boundaryCrossings`）を回し始めの分だけずらす。
    func clickTimes(layout: SliceLayout) -> [TimeInterval] {
        motion.boundaryCrossings(layout: layout, minInterval: Config.clickMinInterval).map { $0 + Self.leadIn }
    }
}

/// 共有動画の 1 コマの値（`ShareVideoTimeline.frames`）。メインスレッドの外の書き出しに渡すので MainActor に閉じ込めない。
nonisolated struct ShareVideoFrame: Equatable, Sendable {
    /// 動画の頭からの秒。
    let time: TimeInterval
    /// 累積回転角。
    let rotation: Double
    /// 止まっているか（止まったスライスを強調する）。
    let stopped: Bool
    /// 結果の帯の現れ具合（0...1）。
    let reveal: Double
}

/// 共有動画の音。回転音のクリックを時刻に焼き（`ClickTrack`）、止まった時刻に決まり音を重ねて、動画の長さの 1 本の波形にする。
enum ShareVideoAudio {
    // swiftlint:disable:next function_parameter_count
    static func mix(
        click: [Float],
        chime: [Float],
        sampleRate: Double,
        clickTimes: [TimeInterval],
        chimeTime: TimeInterval,
        duration: TimeInterval
    ) -> [Float] {
        let total = max(Int(duration * sampleRate), 0)
        guard total > 0 else { return [] }
        var track = ClickTrack.render(click: click, sampleRate: sampleRate, times: clickTimes, gain: Config.clickGain)
        if track.count < total {
            track += [Float](repeating: 0, count: total - track.count)
        } else if track.count > total {
            track.removeLast(track.count - total)
        }
        let start = Int(max(chimeTime, 0) * sampleRate)
        for (index, sample) in chime.enumerated() where start + index < total {
            track[start + index] = min(max(track[start + index] + sample * Config.chimeGain, -1), 1)
        }
        return track
    }
}
