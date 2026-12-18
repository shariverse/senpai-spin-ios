import Foundation

/// 結果が出た瞬間の紙吹雪（SPEC §5.3）。粒は種から決め、位置は時刻からの閉じた式で求める
/// （フレームごとに積み上げないので、描画が遅れても形が崩れない。同じ種なら毎回同じ粒になる）。
/// 位置は描く範囲に対する割合（0...1。y は下向き）。色は立場の色の番号で、View が今のテーマの色に写す。
enum Confetti {
    /// 紙吹雪が消えるまでの秒。
    static let duration: TimeInterval = 1.8
    /// 粒の数。
    static let count = 70
    /// 消え始める秒（終わりのこの秒数前から薄くする）。
    static let fadeOut: TimeInterval = 0.45
    /// 落ちる加速度（範囲の高さに対する割合 / 秒²）。
    static let gravity = 0.9

    /// 粒 1 つ。
    struct Piece: Equatable, Sendable {
        /// 出てくる横の位置（割合）。
        let startX: Double
        /// 出てくるまでの秒。
        let delay: TimeInterval
        /// 落ち始めの速さ（割合 / 秒）。
        let speed: Double
        /// 横に揺れる幅（割合）と速さ（ラジアン / 秒）。
        let sway: Double
        let swayRate: Double
        /// 回る速さ（度 / 秒）。
        let spin: Double
        /// 大きさ（pt）と、縦に対する横の比。
        let size: Double
        let aspect: Double
        /// 色（立場の色の番号）。
        let colorIndex: Int
    }

    /// ある時刻の粒の位置・向き・濃さ。
    struct State: Equatable, Sendable {
        let x: Double
        let y: Double
        let rotation: Double
        let opacity: Double
    }

    /// 種 `seed` から `count` 個の粒を作る。色は `colors` 色のうちから選ぶ。
    static func pieces(seed: UInt64, count: Int = Confetti.count, colors: Int) -> [Piece] {
        var random = SplitMix64(seed: seed)
        return (0..<max(count, 0)).map { _ in
            Piece(
                startX: random.unit(),
                delay: random.unit() * 0.35,
                speed: 0.15 + random.unit() * 0.35,
                sway: 0.02 + random.unit() * 0.05,
                swayRate: 4 + random.unit() * 6,
                spin: (random.unit() * 2 - 1) * 540,
                size: 7 + random.unit() * 6,
                aspect: 0.45 + random.unit() * 0.4,
                colorIndex: Int(random.unit() * Double(max(colors, 1))) % max(colors, 1)
            )
        }
    }

    /// 紙吹雪を始めてから `elapsed` 秒後の粒 `piece` の様子。まだ出ていない・消えたあとは nil。
    static func state(of piece: Piece, at elapsed: TimeInterval) -> State? {
        let time = elapsed - piece.delay
        guard time >= 0, elapsed < duration else { return nil }
        let opacity = elapsed > duration - fadeOut ? max((duration - elapsed) / fadeOut, 0) : 1
        return State(
            x: piece.startX + piece.sway * sin(piece.swayRate * time),
            y: -0.08 + piece.speed * time + 0.5 * gravity * time * time,
            rotation: piece.spin * time,
            opacity: opacity
        )
    }
}

/// 種から決まった列を返す乱数（SplitMix64）。紙吹雪のように、同じ種なら同じ結果にしたいところで使う。
struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }

    /// 0..<1 の一様な値。
    mutating func unit() -> Double {
        Double(next() >> 11) / Double(1 << 53)
    }
}
