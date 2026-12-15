import Foundation

/// 盤面のラベル（参加者の名前）の置き方。スライスの幅が人ごとに違うので、スライスごとに文字の大きさと置く範囲を決める（SPEC §4）。
///
/// ラベルは中心から外へ向かう向き（半径方向）に置く。文字の高さはスライスの横幅に収め、長さは置く範囲の幅で切る
/// （View が `lineLimit(1)` と末尾の省略で実際の字幅に合わせて切る）。細いスライスでは、横幅に余裕のある外側に寄せて小さく置き、
/// それでも `minFontSize` に届かないか、置く範囲が短すぎるときはラベルを省く（確率は一覧と内訳で見える）。
enum WheelLabel {
    /// 基準になる盤面の直径（pt）。文字の大きさはこの直径のときの値で決め、盤面の大きさに比例させる。
    static let referenceDiameter: Double = 320
    /// 基準の直径での文字の大きさの上限（pt）。
    static let baseFontSize: Double = 13
    /// これより小さくなるなら省く（pt。盤面の大きさに依らない）。
    static let minFontSize: Double = 7
    /// ラベルを置く範囲の内側の端（スライスの半径に対する割合）。中心のハブより外。
    static let innerFraction = 0.2
    /// ラベルを置く範囲の外側の端（スライスの半径に対する割合）。縁の線の内側。
    static let outerFraction = 0.93
    /// 文字の高さに対する、スライスの横幅の余裕（横幅のこの割合までに文字の高さを収める）。
    static let heightFill = 0.72
    /// 置く範囲の長さの下限（文字の大きさの倍数）。これより短いと 1 文字と省略記号も入らないので省く。
    static let minLengthInFonts = 1.6

    /// スライス 1 つのラベルの置き方。
    struct Placement: Equatable, Sendable {
        /// 文字の大きさ（pt）。
        let fontSize: Double
        /// 置く範囲の内側の端の、中心からの距離（pt）。
        let innerRadius: Double
        /// 置く範囲の外側の端の、中心からの距離（pt）。
        let outerRadius: Double

        /// 置く範囲の長さ（pt）。ラベルの幅の上限。
        var length: Double { outerRadius - innerRadius }
        /// 置く範囲の中央の、中心からの距離（pt）。ラベルの中心をここに置く。
        var centerRadius: Double { (innerRadius + outerRadius) / 2 }
    }

    /// 幅 `sweep` 度のスライスのラベルの置き方。`radius` はスライスの円の半径（pt）、`diameter` は盤面の直径（pt）。
    /// 省くときは nil。スライスが 1 つだけ（360 度）のときは中央に横書きするので、この関数は使わない。
    static func placement(sweep: Double, radius: Double, diameter: Double) -> Placement? {
        guard sweep > 0, sweep < 360, radius > 0, diameter > 0 else { return nil }
        let maxFontSize = baseFontSize * diameter / referenceDiameter
        let outer = radius * outerFraction
        // 距離 ρ のところのスライスの横幅は 2ρ·sin(幅/2)。文字の高さが収まる最も内側の距離から外の端までに置く
        let halfSine = sin(min(sweep, 180) / 2 * .pi / 180)
        // 外の端の手前（置く範囲の下限の長さだけ内側）で収まる大きさを、文字の大きさの上限にする
        let fittingFontSize = 2 * (outer - maxFontSize * minLengthInFonts) * halfSine * heightFill
        let fontSize = min(maxFontSize, fittingFontSize)
        guard fontSize >= minFontSize else { return nil }
        let inner = max(radius * innerFraction, fontSize / (2 * halfSine * heightFill))
        guard outer - inner >= fontSize * minLengthInFonts else { return nil }
        return Placement(fontSize: fontSize, innerRadius: inner, outerRadius: outer)
    }

    /// スライスの中央の角度 `midAngle`（度、12 時が 0 度・時計回り）に置くラベルの回転（度、画面上の時計回りが正）。
    /// 半径方向に沿わせ、左半分はそのまま回すと文字が上下逆さまになるため 180 度返す。
    static func rotation(midAngle: Double) -> Double {
        midAngle > 180 ? midAngle + 90 : midAngle - 90
    }

    /// スライスが 1 つだけのとき、中央に横書きするラベルの文字の大きさ（pt）。
    static func soloFontSize(diameter: Double) -> Double {
        baseFontSize * 1.3 * diameter / referenceDiameter
    }
}
