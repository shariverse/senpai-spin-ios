// swiftlint:disable file_length
// アプリアイコンの案の第 2 弾（33〜44）。「先輩らしい持ち物・装い（ネクタイなど）」＋「格好いい」の方向で、文字を使わずに描く（Core Graphics）。
// 使い方: swift scripts/make-icon-senpai.swift <出力先のフォルダ>
//   candidate-33.png 〜 candidate-44.png（1024 × 1024）と contact-sheet-2.png（4 列 × 3 行）を書き出す。案はアプリには入れない。
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let canvas: CGFloat = 1_024

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

/// 配色。朱・金・生成り・紺・チャコール・青緑・鋼の青。
enum Ink {
    static let shu = color(0xE2452F)
    static let shuDeep = color(0xB22E1E)
    static let gold = color(0xE9B949)
    static let goldLight = color(0xF8DE8C)
    static let goldDeep = color(0xB8892A)
    static let cream = color(0xFFF6E6)
    static let shirt = color(0xF3EFE7)
    static let navy = color(0x1E2747)
    static let ink = color(0x14161D)
    static let teal = color(0x2F9E8F)
    static let steel = color(0x4A6FA5)
    /// 盤面のスライスの色（大人っぽい深めの色）。
    static let slices = [gold, shu, cream, teal, steel]
}

// MARK: 描くための道具

func gradient(_ colors: [CGColor]) -> CGGradient? {
    CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: nil)
}

/// 地を上から下へのグラデーションで塗り、上の中央を少し明るくする。
func fillBackground(_ top: UInt32, _ bottom: UInt32, in context: CGContext) {
    if let fill = gradient([color(top), color(bottom)]) {
        context.drawLinearGradient(fill, start: CGPoint(x: 0, y: canvas), end: .zero, options: [])
    }
    drawGlow(at: point(512, 900), radius: 760, tint: color(0xFFFFFF, 0.14), in: context)
}

/// `center` から外へ薄れていく光。
func drawGlow(at center: CGPoint, radius: CGFloat, tint: CGColor, in context: CGContext) {
    guard let glow = gradient([tint, tint.copy(alpha: 0) ?? tint]) else { return }
    context.drawRadialGradient(glow, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
}

func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
    CGPoint(x: x, y: y)
}

func circle(_ center: CGPoint, _ radius: CGFloat) -> CGRect {
    CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
}

func polygon(_ points: [CGPoint]) -> CGPath {
    let path = CGMutablePath()
    path.addLines(between: points)
    path.closeSubpath()
    return path
}

func fill(_ path: CGPath, _ fill: CGColor, in context: CGContext) {
    context.addPath(path)
    context.setFillColor(fill)
    context.fillPath()
}

/// 鏡に映した点（中央の縦の線で左右を入れ替える）。
func mirror(_ points: [CGPoint]) -> [CGPoint] {
    points.map { CGPoint(x: canvas - $0.x, y: $0.y) }
}

/// 下向きのネクタイの形。結び目（台形）と大剣（下ほど広がり、先がとがる）。
struct Tie {
    let knot: CGPath
    let blade: CGPath

    init(centerX: CGFloat, knotTop: CGFloat, knot size: CGSize, bladeWidth: CGFloat, tipY: CGFloat) {
        let knotWidth = size.width
        let knotBottom = knotTop - size.height
        knot = polygon([
            CGPoint(x: centerX - knotWidth / 2, y: knotTop), CGPoint(x: centerX + knotWidth / 2, y: knotTop),
            CGPoint(x: centerX + knotWidth * 0.34, y: knotBottom), CGPoint(x: centerX - knotWidth * 0.34, y: knotBottom)
        ])
        let shoulder = tipY + bladeWidth * 0.5
        blade = polygon([
            CGPoint(x: centerX - knotWidth * 0.3, y: knotBottom + 4), CGPoint(x: centerX + knotWidth * 0.3, y: knotBottom + 4),
            CGPoint(x: centerX + bladeWidth / 2, y: shoulder), CGPoint(x: centerX, y: tipY),
            CGPoint(x: centerX - bladeWidth / 2, y: shoulder)
        ])
    }
}

/// 縞の 1 本（色と太さ）。
typealias Stripe = (color: CGColor, width: CGFloat)

/// `path` の中を斜めの縞で塗る（`stripes` の色を `width` ずつ順に、`tilt.period` ごとに繰り返し、`tilt.angle` 度傾けて）。
func fillStripes(_ path: CGPath, base: CGColor, stripes: [Stripe], tilt: (period: CGFloat, angle: CGFloat), in context: CGContext) {
    context.saveGState()
    context.addPath(path)
    context.clip()
    context.setFillColor(base)
    context.fill(CGRect(x: 0, y: 0, width: canvas, height: canvas))
    context.translateBy(x: 512, y: 512)
    context.rotate(by: tilt.angle * .pi / 180)
    var offset: CGFloat = -1_200
    while offset < 1_200 {
        var start = offset
        for stripe in stripes {
            context.setFillColor(stripe.color)
            context.fill(CGRect(x: -1_500, y: start, width: 3_000, height: stripe.width))
            start += stripe.width + 24
        }
        offset += tilt.period
    }
    context.restoreGState()
}

/// ネクタイの左半分に陰を付ける（折り目の立体感）。
func shadeLeftHalf(_ path: CGPath, centerX: CGFloat, in context: CGContext) {
    context.saveGState()
    context.addPath(path)
    context.clip()
    context.setFillColor(color(0x000000, 0.14))
    context.fill(CGRect(x: 0, y: 0, width: centerX, height: canvas))
    context.restoreGState()
}

/// 重みに比例したスライスの盤面。いちばん目のスライスの真ん中を `facing` 度（上が 90、下が -90）に向け、そこから時計回りに並べる。
struct Wheel {
    let center: CGPoint
    let radius: CGFloat
    let weights: [CGFloat]
    let colors: [CGColor]
    let startAngle: CGFloat

    init(center: CGPoint, radius: CGFloat, weights: [CGFloat], colors: [CGColor], facing: CGFloat) {
        self.center = center
        self.radius = radius
        self.weights = weights
        self.colors = colors
        startAngle = facing + 360 * (weights.first ?? 0) / weights.reduce(0, +) / 2
    }
}

/// 盤面のスライスを塗り、境目に `separator` の線を引く。
func drawSlices(_ wheel: Wheel, separator: CGColor, in context: CGContext) {
    let center = wheel.center
    let radius = wheel.radius
    let total = wheel.weights.reduce(0, +)
    var start = wheel.startAngle
    for (index, weight) in wheel.weights.enumerated() {
        let sweep = 360 * weight / total
        let from = start * .pi / 180
        let to = (start - sweep) * .pi / 180
        context.move(to: center)
        context.addArc(center: center, radius: radius, startAngle: from, endAngle: to, clockwise: true)
        context.closePath()
        context.setFillColor(wheel.colors[index % wheel.colors.count])
        context.fillPath()
        start -= sweep
    }
    context.setStrokeColor(separator)
    context.setLineWidth(max(radius * 0.02, 3))
    start = wheel.startAngle
    for weight in wheel.weights {
        let radians = start * .pi / 180
        context.move(to: center)
        context.addLine(to: CGPoint(x: center.x + cos(radians) * radius, y: center.y + sin(radians) * radius))
        context.strokePath()
        start -= 360 * weight / total
    }
}

/// 金の縁の小さな盤面（ボタン・社章・結び目に使う）。いちばん大きいスライスを上に向ける。
func drawMedallion(center: CGPoint, radius: CGFloat, in context: CGContext) {
    if let rim = gradient([Ink.goldLight, Ink.gold, Ink.goldDeep]) {
        context.saveGState()
        context.addEllipse(in: circle(center, radius))
        context.clip()
        let topLeft = CGPoint(x: center.x - radius, y: center.y + radius)
        let bottomRight = CGPoint(x: center.x + radius, y: center.y - radius)
        context.drawLinearGradient(rim, start: topLeft, end: bottomRight, options: [])
        context.restoreGState()
    }
    let weights: [CGFloat] = [4, 2, 2, 1, 1]
    let face = radius * 0.8
    let colors = [Ink.shu, Ink.cream, Ink.navy, Ink.teal, Ink.cream]
    let wheel = Wheel(center: center, radius: face, weights: weights, colors: colors, facing: 90)
    drawSlices(wheel, separator: Ink.goldDeep, in: context)
    context.setFillColor(Ink.gold)
    context.fillEllipse(in: circle(center, radius * 0.16))
}

func drawSparkle(center: CGPoint, size: CGFloat, paint: CGColor, in context: CGContext) {
    let path = CGMutablePath()
    path.move(to: CGPoint(x: center.x, y: center.y + size))
    path.addQuadCurve(to: CGPoint(x: center.x + size, y: center.y), control: center)
    path.addQuadCurve(to: CGPoint(x: center.x, y: center.y - size), control: center)
    path.addQuadCurve(to: CGPoint(x: center.x - size, y: center.y), control: center)
    path.addQuadCurve(to: CGPoint(x: center.x, y: center.y + size), control: center)
    fill(path, paint, in: context)
}

/// 首元の白いシャツの襟（結び目の左右の三角）。
func drawCollar(centerX: CGFloat, knotTop: CGFloat, spread: CGFloat, drop: CGFloat, in context: CGContext) {
    let left = [
        point(centerX - 20, knotTop + 10), point(centerX - spread, knotTop + drop * 0.55), point(centerX - spread * 0.62, knotTop - drop)
    ]
    for points in [left, mirror(left)] {
        let path = polygon(points)
        fill(path, Ink.shirt, in: context)
        context.addPath(path)
        context.setStrokeColor(color(0x000000, 0.18))
        context.setLineWidth(6)
        context.strokePath()
    }
}

// MARK: モチーフ

/// 33. スーツの胸元（白いシャツ・朱のネクタイ・金のタイバー・胸ポケットのチーフ）。
func motifSuit(in context: CGContext) {
    fillBackground(0x3A3E48, 0x1B1D23, in: context)
    fill(polygon([point(330, 1_024), point(694, 1_024), point(512, 330)]), Ink.shirt, in: context)
    let lapel = [point(330, 1_024), point(512, 330), point(470, 290), point(236, 660), point(300, 730), point(176, 790), point(220, 1_024)]
    for points in [lapel, mirror(lapel)] {
        fill(polygon(points), color(0x4A4F5B), in: context)
        context.addPath(polygon(points))
        context.setStrokeColor(color(0x101115))
        context.setLineWidth(8)
        context.strokePath()
    }
    let tie = Tie(centerX: 512, knotTop: 990, knot: CGSize(width: 140, height: 105), bladeWidth: 200, tipY: 380)
    fillStripes(tie.blade, base: Ink.shu, stripes: [(Ink.shuDeep, 26), (Ink.gold, 8)], tilt: (120, 35), in: context)
    fill(tie.knot, Ink.shu, in: context)
    shadeLeftHalf(tie.knot, centerX: 512, in: context)
    context.addPath(CGPath(roundedRect: CGRect(x: 424, y: 640, width: 176, height: 22), cornerWidth: 11, cornerHeight: 11, transform: nil))
    context.setFillColor(Ink.gold)
    context.fillPath()
    context.setStrokeColor(color(0x0E0F12))
    context.setLineWidth(8)
    context.move(to: point(512, 300))
    context.addLine(to: point(512, 0))
    context.strokePath()
    context.setFillColor(Ink.gold)
    context.fillEllipse(in: circle(point(512, 200), 26))
    fill(polygon([point(700, 520), point(740, 600), point(780, 528), point(812, 580), point(830, 530)]), Ink.cream, in: context)
    context.setStrokeColor(color(0x15161B))
    context.move(to: point(680, 516))
    context.addLine(to: point(850, 532))
    context.strokePath()
}

/// 34. レジメンタル・タイ（紺の地に、朱の地・紺と金の斜めの縞のネクタイ）。
func motifRegimental(in context: CGContext) {
    fillBackground(0x26335E, 0x0F1530, in: context)
    fill(polygon([point(300, 1_024), point(724, 1_024), point(680, 880), point(512, 930), point(344, 880)]), Ink.shirt, in: context)
    let tie = Tie(centerX: 512, knotTop: 935, knot: CGSize(width: 168, height: 125), bladeWidth: 270, tipY: 70)
    fillStripes(tie.blade, base: Ink.shu, stripes: [(Ink.navy, 46), (Ink.gold, 12)], tilt: (150, -38), in: context)
    shadeLeftHalf(tie.blade, centerX: 512, in: context)
    fill(tie.knot, Ink.shu, in: context)
    shadeLeftHalf(tie.knot, centerX: 512, in: context)
    drawCollar(centerX: 512, knotTop: 935, spread: 250, drop: 150, in: context)
}

/// 35. ネクタイが針になって、下の盤面の大きいスライス（先輩）を指す。
func motifTiePointer(in context: CGContext) {
    fillBackground(0x22305A, 0x0E1329, in: context)
    let center = point(512, 20)
    drawGlow(at: point(512, 450), radius: 280, tint: color(0xF8DE8C, 0.45), in: context)
    context.setFillColor(Ink.cream)
    context.fillEllipse(in: circle(center, 430))
    let weights: [CGFloat] = [4, 2, 1.5, 1, 1.5, 2, 1, 1.5]
    let wheel = Wheel(center: center, radius: 408, weights: weights, colors: Ink.slices, facing: 90)
    drawSlices(wheel, separator: color(0x0E1329), in: context)
    let tie = Tie(centerX: 512, knotTop: 930, knot: CGSize(width: 134, height: 105), bladeWidth: 200, tipY: 470)
    fill(tie.blade, Ink.shu, in: context)
    shadeLeftHalf(tie.blade, centerX: 512, in: context)
    fill(tie.knot, Ink.shu, in: context)
    shadeLeftHalf(tie.knot, centerX: 512, in: context)
    drawCollar(centerX: 512, knotTop: 930, spread: 210, drop: 125, in: context)
}

/// 36. 結び目が回る盤面のネクタイ（朱の地に紺のネクタイ、まわりに回る軌跡）。
func motifKnotWheel(in context: CGContext) {
    fillBackground(0xF0573D, 0xBF311E, in: context)
    let tie = Tie(centerX: 512, knotTop: 640, knot: CGSize(width: 170, height: 10), bladeWidth: 300, tipY: 90)
    fillStripes(tie.blade, base: Ink.navy, stripes: [(color(0x2C3864), 30)], tilt: (110, 35), in: context)
    shadeLeftHalf(tie.blade, centerX: 512, in: context)
    drawCollar(centerX: 512, knotTop: 800, spread: 290, drop: 180, in: context)
    context.setStrokeColor(Ink.cream)
    context.setLineWidth(18)
    context.setLineCap(.round)
    for (from, to) in [(CGFloat(20), CGFloat(75)), (CGFloat(200), CGFloat(255))] {
        context.addArc(center: point(512, 720), radius: 205, startAngle: from * .pi / 180, endAngle: to * .pi / 180, clockwise: false)
        context.strokePath()
    }
    drawMedallion(center: point(512, 720), radius: 150, in: context)
}

/// 37. サングラスに映る盤面（格好いい先輩）。
func motifShades(in context: CGContext) {
    fillBackground(0xFFD84A, 0xF29A1F, in: context)
    let lenses = [CGRect(x: 140, y: 360, width: 340, height: 270), CGRect(x: 544, y: 360, width: 340, height: 270)]
    context.setFillColor(Ink.ink)
    context.fill(CGRect(x: 110, y: 600, width: 804, height: 64))
    for lens in lenses {
        let path = CGPath(roundedRect: lens, cornerWidth: 110, cornerHeight: 110, transform: nil)
        context.saveGState()
        context.addPath(path)
        context.clip()
        if let dark = gradient([color(0x343A4A), color(0x0B0C10)]) {
            context.drawLinearGradient(dark, start: CGPoint(x: 0, y: lens.maxY), end: CGPoint(x: 0, y: lens.minY), options: [])
        }
        if lens.minX < 512 {
            context.setAlpha(0.9)
            drawMedallion(center: CGPoint(x: lens.midX + 20, y: lens.midY - 10), radius: 105, in: context)
        } else {
            fill(polygon([point(650, 640), point(710, 640), point(610, 360), point(550, 360)]), color(0xFFFFFF, 0.28), in: context)
            fill(polygon([point(740, 640), point(765, 640), point(665, 360), point(640, 360)]), color(0xFFFFFF, 0.2), in: context)
        }
        context.restoreGState()
        context.addPath(path)
        context.setStrokeColor(Ink.ink)
        context.setLineWidth(34)
        context.strokePath()
    }
    context.setStrokeColor(Ink.ink)
    context.setLineWidth(30)
    context.move(to: point(470, 560))
    context.addQuadCurve(to: point(554, 560), control: point(512, 610))
    context.strokePath()
    drawSparkle(center: point(820, 760), size: 56, paint: Ink.cream, in: context)
    drawSparkle(center: point(220, 230), size: 36, paint: Ink.cream, in: context)
}

/// 38. 学ランの第二ボタンが盤面（卒業式に先輩からもらう第二ボタン）。
func motifGakuran(in context: CGContext) {
    fillBackground(0x1E2231, 0x0C0E16, in: context)
    let collar = CGMutablePath()
    collar.move(to: point(120, 1_024))
    collar.addLine(to: point(120, 930))
    collar.addQuadCurve(to: point(904, 930), control: point(512, 760))
    collar.addLine(to: point(904, 1_024))
    collar.closeSubpath()
    fill(collar, color(0x2A2F42), in: context)
    context.setStrokeColor(Ink.shirt)
    context.setLineWidth(16)
    context.move(to: point(120, 1_000))
    context.addQuadCurve(to: point(904, 1_000), control: point(512, 840))
    context.strokePath()
    context.setStrokeColor(color(0x05060A))
    context.setLineWidth(10)
    context.move(to: point(512, 846))
    context.addLine(to: point(512, 0))
    context.strokePath()
    for buttonY in [CGFloat(700), 300, 100] {
        drawGoldButton(center: CGPoint(x: 512, y: buttonY), radius: 46, in: context)
    }
    drawGlow(at: point(512, 500), radius: 230, tint: color(0xF8DE8C, 0.5), in: context)
    drawMedallion(center: point(512, 500), radius: 110, in: context)
    drawSparkle(center: point(680, 620), size: 44, paint: Ink.goldLight, in: context)
    drawSparkle(center: point(350, 410), size: 30, paint: Ink.goldLight, in: context)
}

func drawGoldButton(center: CGPoint, radius: CGFloat, in context: CGContext) {
    guard let metal = gradient([Ink.goldLight, Ink.gold, Ink.goldDeep]) else { return }
    context.saveGState()
    context.addEllipse(in: circle(center, radius))
    context.clip()
    let highlight = CGPoint(x: center.x - radius * 0.3, y: center.y + radius * 0.3)
    let options: CGGradientDrawingOptions = [.drawsAfterEndLocation]
    context.drawRadialGradient(metal, startCenter: highlight, startRadius: 0, endCenter: center, endRadius: radius, options: options)
    context.restoreGState()
}

/// 39. 文字盤が盤面の腕時計（大人の先輩）。
func motifWatch(in context: CGContext) {
    fillBackground(0x2E3138, 0x121317, in: context)
    for strap in [CGRect(x: 380, y: 740, width: 264, height: 320), CGRect(x: 380, y: -36, width: 264, height: 320)] {
        fill(CGPath(roundedRect: strap, cornerWidth: 40, cornerHeight: 40, transform: nil), color(0x6B4128), in: context)
        context.setStrokeColor(color(0xE8C9A0, 0.6))
        context.setLineWidth(5)
        context.setLineDash(phase: 0, lengths: [18, 12])
        context.stroke(strap.insetBy(dx: 22, dy: 22))
        context.setLineDash(phase: 0, lengths: [])
    }
    let center = point(512, 512)
    if let steel = gradient([color(0xF2F3F5), color(0x9EA3AD), color(0xE1E3E7)]) {
        context.saveGState()
        context.addEllipse(in: circle(center, 300))
        context.clip()
        context.drawLinearGradient(steel, start: point(212, 812), end: point(812, 212), options: [])
        context.restoreGState()
    }
    let crown = CGPath(roundedRect: CGRect(x: 800, y: 482, width: 60, height: 60), cornerWidth: 12, cornerHeight: 12, transform: nil)
    fill(crown, color(0xB9BDC5), in: context)
    context.setFillColor(color(0x16181E))
    context.fillEllipse(in: circle(center, 262))
    let weights: [CGFloat] = [4, 2, 2, 1, 1, 2]
    let wheel = Wheel(center: center, radius: 240, weights: weights, colors: Ink.slices, facing: 90)
    drawSlices(wheel, separator: color(0x16181E), in: context)
    context.setStrokeColor(Ink.ink)
    context.setLineCap(.round)
    context.setLineWidth(26)
    context.move(to: center)
    context.addLine(to: CGPoint(x: center.x - 110, y: center.y + 70))
    context.strokePath()
    context.setLineWidth(16)
    context.move(to: center)
    context.addLine(to: CGPoint(x: center.x, y: center.y + 215))
    context.strokePath()
    drawGoldButton(center: center, radius: 30, in: context)
}

/// 40. 襟の社章が盤面（紺のスーツの襟、奥に白いシャツと朱のネクタイ）。
func motifLapelPin(in context: CGContext) {
    fillBackground(0x2A3658, 0x121931, in: context)
    fill(polygon([point(700, 1_024), point(1_024, 1_024), point(1_024, 0), point(820, 0)]), Ink.shirt, in: context)
    fill(polygon([point(900, 1_024), point(1_024, 1_024), point(1_024, 0), point(960, 0)]), Ink.shu, in: context)
    let lapel = [point(0, 1_024), point(720, 1_024), point(600, 760), point(680, 700), point(840, 0), point(0, 0)]
    fill(polygon(lapel), color(0x31406A), in: context)
    context.addPath(polygon(lapel))
    context.setStrokeColor(color(0x0B1022))
    context.setLineWidth(10)
    context.strokePath()
    context.setStrokeColor(color(0xFFF6E6, 0.35))
    context.setLineWidth(5)
    context.setLineDash(phase: 0, lengths: [16, 12])
    context.move(to: point(650, 690))
    context.addLine(to: point(790, 0))
    context.strokePath()
    context.setLineDash(phase: 0, lengths: [])
    context.setFillColor(color(0x000000, 0.35))
    context.fillEllipse(in: circle(point(395, 500), 190))
    drawMedallion(center: point(380, 520), radius: 185, in: context)
}

/// 41. 序列の山形の 3 本線（いちばん上が金）を入れた紺の記章。
func motifChevrons(in context: CGContext) {
    fillBackground(0xEA4D35, 0xB52D1D, in: context)
    let center = point(512, 500)
    context.setFillColor(Ink.navy)
    context.fillEllipse(in: circle(center, 360))
    context.setStrokeColor(Ink.gold)
    context.setLineWidth(28)
    context.strokeEllipse(in: circle(center, 360))
    context.setStrokeColor(Ink.cream)
    context.setLineWidth(6)
    context.strokeEllipse(in: circle(center, 315))
    context.setLineCap(.round)
    context.setLineJoin(.round)
    for (offset, stroke) in [(CGFloat(110), Ink.gold), (CGFloat(-20), Ink.cream), (CGFloat(-150), Ink.cream)] {
        context.setStrokeColor(stroke)
        context.setLineWidth(offset > 0 ? 74 : 58)
        context.move(to: CGPoint(x: 340, y: center.y + offset - 110))
        context.addLine(to: CGPoint(x: 512, y: center.y + offset + 20))
        context.addLine(to: CGPoint(x: 684, y: center.y + offset - 110))
        context.strokePath()
    }
    drawSparkle(center: point(512, 760), size: 48, paint: Ink.gold, in: context)
}

/// 42. メガネとネクタイだけの先輩（顔は描かない）。
func motifGlasses(in context: CGContext) {
    fillBackground(0xFFF1D6, 0xFFD49A, in: context)
    context.setStrokeColor(Ink.navy)
    context.setLineWidth(30)
    context.setLineCap(.round)
    for lens in [point(362, 640), point(662, 640)] {
        context.setFillColor(color(0xFFFFFF, 0.55))
        context.fillEllipse(in: circle(lens, 125))
        context.strokeEllipse(in: circle(lens, 125))
        context.saveGState()
        context.setStrokeColor(color(0xFFFFFF))
        context.setLineWidth(14)
        context.addArc(center: lens, radius: 88, startAngle: 110 * .pi / 180, endAngle: 160 * .pi / 180, clockwise: false)
        context.strokePath()
        context.restoreGState()
    }
    context.move(to: point(487, 660))
    context.addQuadCurve(to: point(537, 660), control: point(512, 690))
    context.move(to: point(237, 660))
    context.addLine(to: point(140, 700))
    context.move(to: point(787, 660))
    context.addLine(to: point(884, 700))
    context.strokePath()
    let tie = Tie(centerX: 512, knotTop: 380, knot: CGSize(width: 120, height: 90), bladeWidth: 190, tipY: -20)
    fill(tie.blade, Ink.shu, in: context)
    shadeLeftHalf(tie.blade, centerX: 512, in: context)
    fill(tie.knot, Ink.shu, in: context)
    shadeLeftHalf(tie.knot, centerX: 512, in: context)
    drawCollar(centerX: 512, knotTop: 380, spread: 200, drop: 120, in: context)
}

/// 回転の軌跡の弧（半径・太さ・色・描き始めの角度）。
struct Trail {
    let radius: CGFloat
    let width: CGFloat
    let stroke: CGColor
    let from: CGFloat
}

/// 43. 回るネクタイ（金のネクタイのまわりに回転の軌跡）。
func motifSpinningTie(in context: CGContext) {
    fillBackground(0x232A52, 0x0B0D1A, in: context)
    let center = point(512, 512)
    context.setLineCap(.round)
    let trails = [
        Trail(radius: 395, width: 26, stroke: Ink.shu, from: 110),
        Trail(radius: 340, width: 14, stroke: Ink.cream, from: 300),
        Trail(radius: 440, width: 10, stroke: Ink.gold, from: 250)
    ]
    for trail in trails {
        context.setStrokeColor(trail.stroke)
        context.setLineWidth(trail.width)
        let from = trail.from * .pi / 180
        context.addArc(center: center, radius: trail.radius, startAngle: from, endAngle: from + .pi * 150 / 180, clockwise: false)
        context.strokePath()
    }
    context.saveGState()
    context.translateBy(x: 512, y: 512)
    context.rotate(by: -28 * .pi / 180)
    context.translateBy(x: -512, y: -512)
    let tie = Tie(centerX: 512, knotTop: 860, knot: CGSize(width: 150, height: 115), bladeWidth: 250, tipY: 150)
    fillStripes(tie.blade, base: Ink.gold, stripes: [(Ink.shu, 34), (Ink.navy, 10)], tilt: (140, 35), in: context)
    shadeLeftHalf(tie.blade, centerX: 512, in: context)
    fill(tie.knot, Ink.gold, in: context)
    shadeLeftHalf(tie.knot, centerX: 512, in: context)
    context.restoreGState()
}

/// 44. ネクタイの形に切り抜いた盤面（結び目を中心に、重みの違うスライス）。
func motifTieWheel(in context: CGContext) {
    fillBackground(0x1C1F28, 0x0A0B0F, in: context)
    let tie = Tie(centerX: 512, knotTop: 930, knot: CGSize(width: 200, height: 135), bladeWidth: 390, tipY: 70)
    context.saveGState()
    context.addPath(tie.blade)
    context.clip()
    let pattern: [CGFloat] = [2.4, 1, 1.4, 1, 1.8, 1.1, 1, 1.5]
    let weights = pattern + pattern + pattern
    let wheel = Wheel(center: point(512, 795), radius: 900, weights: weights, colors: Ink.slices, facing: -90)
    drawSlices(wheel, separator: color(0x0A0B0F), in: context)
    context.restoreGState()
    if let metal = gradient([Ink.goldLight, Ink.gold, Ink.goldDeep]) {
        context.saveGState()
        context.addPath(tie.knot)
        context.clip()
        context.drawLinearGradient(metal, start: point(412, 930), end: point(612, 795), options: [])
        context.restoreGState()
    }
    for path in [tie.blade, tie.knot] {
        context.addPath(path)
        context.setStrokeColor(Ink.gold)
        context.setLineWidth(12)
        context.setLineJoin(.round)
        context.strokePath()
    }
}

let motifs: [(name: String, draw: (CGContext) -> Void)] = [
    ("スーツの胸元", motifSuit), ("レジメンタル・タイ", motifRegimental), ("ネクタイが針", motifTiePointer),
    ("結び目が盤面", motifKnotWheel), ("サングラス", motifShades), ("学ランの第二ボタン", motifGakuran),
    ("腕時計", motifWatch), ("襟の社章", motifLapelPin), ("序列の記章", motifChevrons),
    ("メガネとネクタイ", motifGlasses), ("回るネクタイ", motifSpinningTie), ("ネクタイ形の盤面", motifTieWheel)
]

// MARK: 書き出し

/// アプリのアイコンにした案（35. ネクタイが針。#44）
let appIconMotif = motifTiePointer

/// `opaque` はアルファの無い画像（App Store のアイコンはアルファを持てない）
func makeImage(size: CGSize, opaque: Bool = false, draw: (CGContext) -> Void) -> CGImage? {
    guard let context = CGContext(
        data: nil,
        width: Int(size.width),
        height: Int(size.height),
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: (opaque ? CGImageAlphaInfo.noneSkipLast : CGImageAlphaInfo.premultipliedLast).rawValue
    ) else { return nil }
    draw(context)
    return context.makeImage()
}

func write(_ image: CGImage, to url: URL) {
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(destination, image, nil)
    CGImageDestinationFinalize(destination)
}

/// 一覧（4 列 × 3 行）。角を丸めた縮小を並べる（番号は PR の本文の表で示す）。
func contactSheet(_ images: [CGImage], columns: Int) -> CGImage? {
    let cell: CGFloat = 260
    let thumb: CGFloat = 220
    let rows = (images.count + columns - 1) / columns
    let size = CGSize(width: cell * CGFloat(columns) + 20, height: cell * CGFloat(rows) + 20)
    return makeImage(size: size) { context in
        context.setFillColor(color(0xF4F1EA))
        context.fill(CGRect(origin: .zero, size: size))
        for (index, image) in images.enumerated() {
            let originX = 10 + CGFloat(index % columns) * cell + (cell - thumb) / 2
            let originY = size.height - 10 - CGFloat(index / columns + 1) * cell + (cell - thumb) / 2
            let rect = CGRect(x: originX, y: originY, width: thumb, height: thumb)
            context.saveGState()
            context.addPath(CGPath(roundedRect: rect, cornerWidth: thumb * 0.225, cornerHeight: thumb * 0.225, transform: nil))
            context.clip()
            context.draw(image, in: rect)
            context.restoreGState()
        }
    }
}

let arguments = CommandLine.arguments
if arguments.count == 3, arguments[1] == "--app-icon" {
    let url = URL(fileURLWithPath: arguments[2])
    guard let image = makeImage(size: CGSize(width: canvas, height: canvas), opaque: true, draw: appIconMotif) else { exit(1) }
    write(image, to: url)
    print("書き出しました: \(url.path)")
    exit(0)
}
guard arguments.count > 1 else {
    print("使い方: swift scripts/make-icon-senpai.swift <出力先のフォルダ>（案と一覧）")
    print("       swift scripts/make-icon-senpai.swift --app-icon <PNG のパス>（アプリのアイコン）")
    exit(1)
}
let output = URL(fileURLWithPath: arguments[1])
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
var images: [CGImage] = []
for (index, motif) in motifs.enumerated() {
    guard let image = makeImage(size: CGSize(width: canvas, height: canvas), draw: motif.draw) else { continue }
    write(image, to: output.appendingPathComponent(String(format: "candidate-%02d.png", 33 + index)))
    images.append(image)
}
if let sheet = contactSheet(images, columns: 4) {
    write(sheet, to: output.appendingPathComponent("contact-sheet-2.png"))
}
print("書き出しました: \(output.path)")
