// アプリアイコンの案を描く（Core Graphics）。「先輩」の要素 ＋ ポップな見た目で、モチーフ 8 つ × 配色 4 つの 32 案と、並べた一覧を書き出す。
// 使い方: swift scripts/make-icon.swift --candidates <出力先のフォルダ>
//   candidate-01.png 〜 candidate-32.png（1024 × 1024）と contact-sheet.png（列 = モチーフ、行 = 配色）を書き出す。
// 文字は同梱の書体（SenpaiSpin/Resources/Fonts の Zen Maru Gothic Black）で描く。案はアプリには入れない（選んだものを別の PR で入れる）。
import AppKit
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

let canvas: CGFloat = 1_024

func color(_ hex: UInt32) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: 1
    )
}

/// 配色。地のグラデーション（上・下）、線と文字、明るい面、目立たせる色、立場の色。
struct Palette {
    let name: String
    let top: CGColor
    let bottom: CGColor
    let line: CGColor
    let paper: CGColor
    let accent: CGColor
    let accentText: CGColor
    let tiers: [CGColor]
}

let tierColors = [color(0xFF8E7F), color(0xFFB561), color(0xF5D547), color(0x7ED6A0), color(0x7CC2EE)]

/// 配色を色の値（地の上・地の下・線と文字・明るい面・目立たせる色・目立たせる色の上の文字）から作る。
func palette(_ name: String, _ hexes: [UInt32]) -> Palette {
    let colors = hexes.map(color)
    return Palette(
        name: name,
        top: colors[0],
        bottom: colors[1],
        line: colors[2],
        paper: colors[3],
        accent: colors[4],
        accentText: colors[5],
        tiers: tierColors
    )
}

let palettes = [
    palette("朱", [0xFF6A4D, 0xD93A26, 0x2B2F3B, 0xFFF8EC, 0xFFD23F, 0x2B2F3B]),
    palette("レモン", [0xFFE36E, 0xFFC23C, 0x2B2F3B, 0xFFFDF8, 0xD93A26, 0xFFFDF8]),
    palette("パステル", [0x9FDCFF, 0xC3ABFF, 0x2B2F3B, 0xFFFFFF, 0xD93A26, 0xFFFFFF]),
    palette("ナイト", [0x30356A, 0x15172C, 0xFFF8EC, 0xFFF8EC, 0xFFD23F, 0x15172C])
]

// MARK: 描くための道具

func registerFont() {
    let script = URL(fileURLWithPath: #filePath)
    let root = script.deletingLastPathComponent().deletingLastPathComponent()
    let font = root.appendingPathComponent("SenpaiSpin/Resources/Fonts/ZenMaruGothic-Black.ttf")
    CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil)
}

func font(_ size: CGFloat) -> NSFont {
    NSFont(name: "ZenMaruGothic-Black", size: size) ?? NSFont.systemFont(ofSize: size, weight: .black)
}

/// 文字を `center` を中心に描く。`outline` を渡すと縁取りする（太さは文字の大きさに対する % ）。
func drawText(_ text: String, size: CGFloat, fill: CGColor, center: CGPoint, outline: CGColor? = nil, in context: CGContext) {
    var attributes: [NSAttributedString.Key: Any] = [.font: font(size), .foregroundColor: NSColor(cgColor: fill) ?? .white]
    if let outline {
        attributes[.strokeColor] = NSColor(cgColor: outline)
        attributes[.strokeWidth] = -7
    }
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
    let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    context.textPosition = CGPoint(x: center.x - bounds.midX, y: center.y - bounds.midY)
    CTLineDraw(line, context)
}

func fillBackground(_ palette: Palette, in context: CGContext) {
    let colors = [palette.top, palette.bottom] as CFArray
    guard let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors, locations: [0, 1]) else { return }
    context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: canvas), end: .zero, options: [])
}

func circle(_ center: CGPoint, _ radius: CGFloat) -> CGRect {
    CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
}

/// 重みに比例したスライスのルーレット。12 時から時計回りに、`weights` の順で `colors` を塗る。縁と中心のハブ付き。
func drawWheel(center: CGPoint, radius: CGFloat, weights: [CGFloat], palette: Palette, hub: CGFloat = 0.14, in context: CGContext) {
    let total = weights.reduce(0, +)
    context.setFillColor(palette.line)
    context.fillEllipse(in: circle(center, radius * 1.08))
    var start: CGFloat = 90
    for (index, weight) in weights.enumerated() {
        let sweep = 360 * weight / total
        context.move(to: center)
        let from = start * .pi / 180
        let to = (start - sweep) * .pi / 180
        context.addArc(center: center, radius: radius, startAngle: from, endAngle: to, clockwise: true)
        context.closePath()
        context.setFillColor(palette.tiers[index % palette.tiers.count])
        context.fillPath()
        start -= sweep
    }
    context.setStrokeColor(color(0xFFFDF8))
    context.setLineWidth(radius * 0.025)
    start = 90
    for weight in weights {
        let radians = start * .pi / 180
        context.move(to: center)
        context.addLine(to: CGPoint(x: center.x + cos(radians) * radius, y: center.y + sin(radians) * radius))
        context.strokePath()
        start -= 360 * weight / total
    }
    guard hub > 0 else { return }
    context.setFillColor(color(0xFFFDF8))
    context.fillEllipse(in: circle(center, radius * hub))
    context.setFillColor(palette.accent == color(0xFFD23F) ? color(0xD93A26) : palette.accent)
    context.fillEllipse(in: circle(center, radius * hub * 0.4))
}

/// 盤面の上の下向きの針。
func drawPointer(tip: CGPoint, width: CGFloat, palette: Palette, in context: CGContext) {
    context.move(to: tip)
    context.addLine(to: CGPoint(x: tip.x - width / 2, y: tip.y + width * 1.15))
    context.addLine(to: CGPoint(x: tip.x + width / 2, y: tip.y + width * 1.15))
    context.closePath()
    context.setFillColor(palette.accent == color(0xFFD23F) ? color(0xFFD23F) : color(0xD93A26))
    context.setStrokeColor(color(0xFFFDF8))
    context.setLineWidth(width * 0.12)
    context.setLineJoin(.round)
    context.drawPath(using: .fillStroke)
}

func roundedRect(_ rect: CGRect, radius: CGFloat, in context: CGContext) {
    context.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
}

// MARK: モチーフ

/// 1. 広さの違うルーレット（大きいスライス = 先輩）。
func motifWheel(_ palette: Palette, in context: CGContext) {
    let center = CGPoint(x: 512, y: 470)
    drawWheel(center: center, radius: 330, weights: [4, 2, 2, 1, 1], palette: palette, in: context)
    drawPointer(tip: CGPoint(x: 512, y: 470 + 330 - 40), width: 120, palette: palette, in: context)
}

/// 2. 「先」のはんこ。
func motifStamp(_ palette: Palette, in context: CGContext) {
    let center = CGPoint(x: 512, y: 512)
    context.setFillColor(palette.accent)
    context.fillEllipse(in: circle(center, 360))
    context.setStrokeColor(palette.accentText)
    context.setLineWidth(22)
    context.strokeEllipse(in: circle(center, 300))
    drawText("先", size: 400, fill: palette.accentText, center: CGPoint(x: 512, y: 500), in: context)
}

/// 3. 「先輩」の丸文字のロゴ（少し傾けて、下に「スピン」）。
func motifWordmark(_ palette: Palette, in context: CGContext) {
    context.saveGState()
    context.translateBy(x: 512, y: 560)
    context.rotate(by: 6 * .pi / 180)
    drawText("先輩", size: 370, fill: palette.paper, center: .zero, outline: palette.line, in: context)
    context.restoreGState()
    roundedRect(CGRect(x: 292, y: 190, width: 440, height: 150), radius: 75, in: context)
    context.setFillColor(palette.accent)
    context.fillPath()
    drawText("スピン", size: 104, fill: palette.accentText, center: CGPoint(x: 512, y: 265), in: context)
}

/// 4. 中心に「先」を置いたルーレット。
func motifWheelSen(_ palette: Palette, in context: CGContext) {
    let center = CGPoint(x: 512, y: 480)
    drawWheel(center: center, radius: 340, weights: [3, 3, 2, 2, 1, 1], palette: palette, hub: 0, in: context)
    context.setFillColor(color(0xFFFDF8))
    context.fillEllipse(in: circle(center, 150))
    context.setStrokeColor(color(0x2B2F3B))
    context.setLineWidth(16)
    context.strokeEllipse(in: circle(center, 150))
    drawText("先", size: 190, fill: color(0xD93A26), center: CGPoint(x: 512, y: 472), in: context)
    drawPointer(tip: CGPoint(x: 512, y: 480 + 340 - 36), width: 110, palette: palette, in: context)
}

/// 5. ルーレット柄のネクタイ（上司・先輩）。
func motifTie(_ palette: Palette, in context: CGContext) {
    // 襟
    context.setFillColor(palette.paper)
    context.move(to: CGPoint(x: 250, y: 900))
    context.addLine(to: CGPoint(x: 512, y: 700))
    context.addLine(to: CGPoint(x: 774, y: 900))
    context.addLine(to: CGPoint(x: 774, y: 1_024))
    context.addLine(to: CGPoint(x: 250, y: 1_024))
    context.closePath()
    context.fillPath()
    // ネクタイの本体を斜めの帯で塗る
    let tie = CGMutablePath()
    tie.move(to: CGPoint(x: 512, y: 690))
    tie.addLine(to: CGPoint(x: 620, y: 560))
    tie.addLine(to: CGPoint(x: 660, y: 200))
    tie.addLine(to: CGPoint(x: 512, y: 70))
    tie.addLine(to: CGPoint(x: 364, y: 200))
    tie.addLine(to: CGPoint(x: 404, y: 560))
    tie.closeSubpath()
    context.saveGState()
    context.addPath(tie)
    context.clip()
    for (index, band) in stride(from: -200, to: 1_000, by: 120).enumerated() {
        context.setFillColor(palette.tiers[index % palette.tiers.count])
        context.move(to: CGPoint(x: 0, y: CGFloat(band)))
        context.addLine(to: CGPoint(x: 1_024, y: CGFloat(band) + 300))
        context.addLine(to: CGPoint(x: 1_024, y: CGFloat(band) + 420))
        context.addLine(to: CGPoint(x: 0, y: CGFloat(band) + 120))
        context.closePath()
        context.fillPath()
    }
    context.restoreGState()
    context.addPath(tie)
    context.setStrokeColor(palette.line)
    context.setLineWidth(18)
    context.strokePath()
    drawKnot(palette, in: context)
}

func drawKnot(_ palette: Palette, in context: CGContext) {
    roundedRect(CGRect(x: 440, y: 640, width: 144, height: 120), radius: 30, in: context)
    context.setFillColor(palette.accent)
    context.setStrokeColor(palette.line)
    context.setLineWidth(18)
    context.drawPath(using: .fillStroke)
}

/// 6. 学帽とルーレット。
func motifCap(_ palette: Palette, in context: CGContext) {
    drawWheel(center: CGPoint(x: 512, y: 360), radius: 250, weights: [4, 2, 2, 1, 1], palette: palette, in: context)
    // 帽子の山
    let crown = CGMutablePath()
    crown.move(to: CGPoint(x: 250, y: 620))
    crown.addCurve(to: CGPoint(x: 774, y: 620), control1: CGPoint(x: 250, y: 960), control2: CGPoint(x: 774, y: 960))
    crown.closeSubpath()
    context.addPath(crown)
    context.setFillColor(color(0x2B2F3B))
    context.setStrokeColor(palette.paper)
    context.setLineWidth(14)
    context.drawPath(using: .fillStroke)
    // つば
    context.setFillColor(color(0x1A1C26))
    context.fillEllipse(in: CGRect(x: 210, y: 570, width: 604, height: 110))
    // 帯と記章
    context.setFillColor(palette.accent)
    context.fill(CGRect(x: 262, y: 640, width: 500, height: 44))
    context.setFillColor(color(0xFFD23F))
    context.fillEllipse(in: circle(CGPoint(x: 512, y: 790), 70))
    drawText("先", size: 96, fill: color(0x2B2F3B), center: CGPoint(x: 512, y: 786), in: context)
}

/// 序列の段の 1 つ。
struct RankStep {
    let rect: CGRect
    let label: String
    let tier: Int
}

/// 7. 序列の段（表彰台のような 3 段。いちばん高い段が先輩）。
func motifRank(_ palette: Palette, in context: CGContext) {
    let steps = [
        RankStep(rect: CGRect(x: 120, y: 150, width: 250, height: 330), label: "同", tier: 1),
        RankStep(rect: CGRect(x: 387, y: 150, width: 250, height: 520), label: "先", tier: 0),
        RankStep(rect: CGRect(x: 654, y: 150, width: 250, height: 230), label: "後", tier: 2)
    ]
    for step in steps {
        roundedRect(step.rect, radius: 36, in: context)
        context.setFillColor(palette.tiers[step.tier])
        context.setStrokeColor(palette.line)
        context.setLineWidth(18)
        context.drawPath(using: .fillStroke)
        let labelCenter = CGPoint(x: step.rect.midX, y: step.rect.maxY - 110)
        drawText(step.label, size: 150, fill: color(0x2B2F3B), center: labelCenter, in: context)
    }
    drawStar(center: CGPoint(x: 512, y: 810), radius: 120, fill: palette.accent, stroke: palette.line, in: context)
}

func drawStar(center: CGPoint, radius: CGFloat, fill: CGColor, stroke: CGColor, in context: CGContext) {
    for point in 0..<10 {
        let angle = CGFloat(point) * .pi / 5 + .pi / 2
        let length = point.isMultiple(of: 2) ? radius : radius * 0.45
        let vertex = CGPoint(x: center.x + cos(angle) * length, y: center.y + sin(angle) * length)
        if point == 0 { context.move(to: vertex) } else { context.addLine(to: vertex) }
    }
    context.closePath()
    context.setFillColor(fill)
    context.setStrokeColor(stroke)
    context.setLineWidth(16)
    context.setLineJoin(.round)
    context.drawPath(using: .fillStroke)
}

/// 8. 「先輩！」の吹き出し。
func motifBubble(_ palette: Palette, in context: CGContext) {
    let bubble = CGMutablePath()
    bubble.addRoundedRect(in: CGRect(x: 110, y: 330, width: 804, height: 470), cornerWidth: 200, cornerHeight: 200)
    bubble.move(to: CGPoint(x: 300, y: 350))
    bubble.addLine(to: CGPoint(x: 220, y: 170))
    bubble.addLine(to: CGPoint(x: 440, y: 340))
    context.addPath(bubble)
    context.setFillColor(palette.paper)
    context.setStrokeColor(palette.line == color(0xFFF8EC) ? palette.accent : palette.line)
    context.setLineWidth(22)
    context.setLineJoin(.round)
    context.drawPath(using: .fillStroke)
    drawText("先輩！", size: 250, fill: color(0xD93A26), center: CGPoint(x: 512, y: 565), outline: color(0x2B2F3B), in: context)
    drawWheel(center: CGPoint(x: 810, y: 200), radius: 110, weights: [3, 2, 1], palette: palette, in: context)
}

let motifs: [(name: String, draw: (Palette, CGContext) -> Void)] = [
    ("ルーレット", motifWheel), ("はんこ", motifStamp), ("ロゴ", motifWordmark), ("先の盤面", motifWheelSen),
    ("ネクタイ", motifTie), ("学帽", motifCap), ("序列", motifRank), ("吹き出し", motifBubble)
]

// MARK: 書き出し

func makeImage(size: CGSize, draw: (CGContext) -> Void) -> CGImage? {
    guard let context = CGContext(
        data: nil,
        width: Int(size.width),
        height: Int(size.height),
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }
    draw(context)
    return context.makeImage()
}

func write(_ image: CGImage, to url: URL) {
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(destination, image, nil)
    CGImageDestinationFinalize(destination)
}

func candidate(motif: Int, palette: Palette) -> CGImage? {
    makeImage(size: CGSize(width: canvas, height: canvas)) { context in
        fillBackground(palette, in: context)
        motifs[motif].draw(palette, context)
    }
}

/// 一覧（列 = モチーフ、行 = 配色）。角を丸めた縮小と番号を並べる。
func contactSheet(_ images: [[CGImage]]) -> CGImage? {
    let cell: CGFloat = 240
    let thumb: CGFloat = 200
    let label: CGFloat = 44
    let columns = images.first?.count ?? 0
    let size = CGSize(width: cell * CGFloat(columns) + 24, height: (cell + label) * CGFloat(images.count) + 24)
    return makeImage(size: size) { context in
        context.setFillColor(color(0xF4F1EA))
        context.fill(CGRect(origin: .zero, size: size))
        for (row, line) in images.enumerated() {
            for (column, image) in line.enumerated() {
                let originX = 24 + CGFloat(column) * cell + (cell - thumb) / 2 - 12
                let originY = size.height - 24 - CGFloat(row + 1) * (cell + label) + label
                let rect = CGRect(x: originX, y: originY, width: thumb, height: thumb)
                context.saveGState()
                roundedRect(rect, radius: thumb * 0.225, in: context)
                context.clip()
                context.draw(image, in: rect)
                context.restoreGState()
                let number = String(format: "%02d", row * columns + column + 1)
                drawText(number, size: 30, fill: color(0x2B2F3B), center: CGPoint(x: rect.midX, y: originY - 22), in: context)
            }
        }
    }
}

let arguments = CommandLine.arguments
guard let flag = arguments.firstIndex(of: "--candidates"), arguments.indices.contains(flag + 1) else {
    print("使い方: swift scripts/make-icon.swift --candidates <出力先のフォルダ>")
    exit(1)
}
registerFont()
let output = URL(fileURLWithPath: arguments[flag + 1])
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
var rows: [[CGImage]] = []
for (row, palette) in palettes.enumerated() {
    var line: [CGImage] = []
    for column in motifs.indices {
        guard let image = candidate(motif: column, palette: palette) else { continue }
        let number = String(format: "%02d", row * motifs.count + column + 1)
        write(image, to: output.appendingPathComponent("candidate-\(number).png"))
        line.append(image)
    }
    rows.append(line)
}
if let sheet = contactSheet(rows) {
    write(sheet, to: output.appendingPathComponent("contact-sheet.png"))
}
print("書き出しました: \(output.path)")
