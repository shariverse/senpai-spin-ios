import AVFoundation
import SwiftUI
import UIKit

/// 共有動画（SPEC §9.2）を作る。1080 × 1920 px・30 fps・約 7 秒で、回り始めから止まって結果の帯が出るまでを、回転音・決まり音付きで書き出す。
/// 画面の録画ではなく、画面の外で描き直す（UI が写り込まない）。
///
/// 絵は先に部品ごとに画像に焼き（`ShareVideoLayers`。MainActor の `ImageRenderer`）、コマごとには盤面の画像を回して重ねるだけにする
/// （`ShareVideoWriter`。メインスレッドの外）。外観のモードによらずライトの配色。アプリ名は Pro でも消さない。
@MainActor
enum ShareVideoRenderer {
    /// 動画を作って一時ファイルの URL を返す。`progress` は 0...1 の進み具合（メインスレッドで呼ぶ）。
    static func render(
        roster: Roster,
        outcome: SpinOutcome,
        endRotation: Double,
        spinDistance: Double,
        theme: WheelTheme = .standard,
        progress: @escaping @MainActor (Double) -> Void
    ) async throws -> URL {
        let timeline = ShareVideoTimeline(endRotation: endRotation, distance: spinDistance)
        let layers = try ShareVideoLayers.make(roster: roster, outcome: outcome, theme: theme)
        let audio = ShareVideoSound.make(timeline: timeline, layout: SliceLayout(entries: roster.entries))
        removeOldVideos()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(filePrefix)\(UUID().uuidString).mp4")
        try await ShareVideoWriter.write(layers: layers, frames: timeline.frames, audio: audio, to: url) { value in
            Task { @MainActor in progress(value) }
        }
        return url
    }
}

extension ShareVideoRenderer {
    /// 書き出す動画のファイル名の頭。
    static let filePrefix = "senpai-spin-"

    /// 前に作った動画を一時フォルダから消す（作るたびに数 MB ずつ残らないように）。
    static func removeOldVideos() {
        let directory = FileManager.default.temporaryDirectory
        let names = (try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []
        for name in names where name.hasPrefix(filePrefix) && name.hasSuffix(".mp4") {
            try? FileManager.default.removeItem(at: directory.appendingPathComponent(name))
        }
    }
}

/// 動画の部品（画像）と置き場所。どれも `scale = 1` で焼くので 1 pt = 1 px。
nonisolated struct ShareVideoLayers: Sendable {
    static let size = CGSize(width: 1080, height: 1920)
    static let wheelSide: CGFloat = 900
    /// 盤面の中心。
    static let wheelCenter = CGPoint(x: 540, y: 980)
    /// 結果の帯の中心。
    static let resultCenter = CGPoint(x: 540, y: 1560)

    /// 地・題名・見出し・ルールの 1 文・ハッシュタグ・盤面の影（回っても変わらない）。
    let background: UIImage
    /// 盤面（強調なし）。
    let wheel: UIImage
    /// 盤面（止まったスライスを強調）。
    let wheelHighlighted: UIImage
    let pointer: UIImage
    /// 結果の帯。
    let result: UIImage

    @MainActor
    static func make(roster: Roster, outcome: SpinOutcome, theme: WheelTheme = .standard) throws -> ShareVideoLayers {
        let entries = roster.entries
        let layout = SliceLayout(entries: entries)
        guard let background = image(ShareVideoBackgroundView(roster: roster), opaque: true, theme: theme),
              let wheel = image(
                  WheelFaceView(entries: entries, layout: layout, side: wheelSide, animated: false), opaque: false, theme: theme
              ),
              let highlighted = image(
                  WheelFaceView(entries: entries, layout: layout, side: wheelSide, highlight: outcome.index, animated: false),
                  opaque: false,
                  theme: theme
              ),
              let pointer = image(WheelPointerView(width: 64, height: 76).padding(8), opaque: false, theme: theme),
              let result = image(ShareVideoResultView(outcome: outcome), opaque: false, theme: theme)
        else { throw ShareVideoError.renderingFailed }
        return ShareVideoLayers(background: background, wheel: wheel, wheelHighlighted: highlighted, pointer: pointer, result: result)
    }

    @MainActor
    private static func image(_ content: some View, opaque: Bool, theme: WheelTheme) -> UIImage? {
        let renderer = ImageRenderer(content: content.environment(\.colorScheme, .light).environment(\.wheelTheme, theme))
        renderer.scale = 1
        renderer.isOpaque = opaque
        return renderer.uiImage
    }
}

/// 動画の地（回っても変わらない部分）。
private struct ShareVideoBackgroundView: View {
    let roster: Roster

    var body: some View {
        ZStack {
            Theme.paper
            Circle()
                .fill(Theme.paper)
                .frame(width: ShareVideoLayers.wheelSide, height: ShareVideoLayers.wheelSide)
                .shadow(color: Theme.wheelShadow, radius: 24, y: 14)
                .position(ShareVideoLayers.wheelCenter)
            VStack(spacing: 6) {
                Text(L10n.appName)
                    .font(Theme.Typography.fixed(size: 60, weight: .black))
                    .foregroundStyle(Theme.ink)
                Text(L10n.tagline)
                    .font(Theme.Typography.fixed(size: 30))
                    .foregroundStyle(Theme.subInk)
                Text(roster.task.isEmpty ? L10n.videoHeading : L10n.videoHeadingTask(roster.task))
                    .font(Theme.Typography.fixed(size: 64, weight: .black))
                    .foregroundStyle(Theme.shuText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.top, 48)
            }
            .padding(.horizontal, 80)
            .position(x: 540, y: 290)
            VStack(spacing: 28) {
                Text(L10n.ruleSentence(roster.ruleKind))
                    .font(Theme.Typography.fixed(size: 36, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 12)
                    .background(Capsule().fill(Theme.card))
                    .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 2))
                Text(L10n.shareHashtag)
                    .font(Theme.Typography.fixed(size: 32, weight: .bold))
                    .foregroundStyle(Theme.subInk)
            }
            .position(x: 540, y: 1760)
        }
        .frame(width: ShareVideoLayers.size.width, height: ShareVideoLayers.size.height)
    }
}

/// 動画の結果の帯（「田中 に決定！」を立場の色の帯で）。
private struct ShareVideoResultView: View {
    let outcome: SpinOutcome
    @Environment(\.wheelTheme) private var wheelTheme

    var body: some View {
        Text(L10n.shareDecidedLine(outcome.label))
            .font(Theme.Typography.fixed(size: 84, weight: .black))
            .foregroundStyle(Theme.onTier)
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .padding(.horizontal, 64)
            .padding(.vertical, 20)
            .background(Capsule().fill(Theme.tierColor(rank: outcome.tierRank, theme: wheelTheme)))
            .shadow(color: Theme.pointerShadow, radius: 12, y: 6)
            .padding(24)
            .frame(maxWidth: 1000)
    }
}

/// 動画の音（44.1 kHz・モノラルの波形）。音源が読めなければ無音の動画にする。
nonisolated struct ShareVideoSound: Sendable {
    let samples: [Float]
    let sampleRate: Double

    @MainActor
    static func make(timeline: ShareVideoTimeline, layout: SliceLayout) -> ShareVideoSound? {
        guard let click = load("click"), let chime = load("chime"), click.sampleRate == chime.sampleRate else { return nil }
        let samples = ShareVideoAudio.mix(
            click: click.samples,
            chime: chime.samples,
            sampleRate: click.sampleRate,
            clickTimes: timeline.clickTimes(layout: layout),
            chimeTime: timeline.stopTime,
            duration: timeline.duration
        )
        return ShareVideoSound(samples: samples, sampleRate: click.sampleRate)
    }

    private static func load(_ name: String) -> (samples: [Float], sampleRate: Double)? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav"),
              let file = try? AVAudioFile(forReading: url),
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: buffer)) != nil,
              let channel = buffer.floatChannelData?.pointee
        else { return nil }
        return (Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength))), file.processingFormat.sampleRate)
    }
}

nonisolated enum ShareVideoError: Error {
    case renderingFailed
    case writingFailed
}

/// コマを重ねて H.264 の mp4 に書き出し、音を AAC で入れる。メインスレッドの外で動く。
nonisolated enum ShareVideoWriter {
    /// コマの速さ（`ShareVideoTimeline.fps` と同じ。`ShareVideoTests` が確かめる）。
    static let fps: Int32 = 30

    /// 書き出しの音の入力と、その元の波形。
    private struct AudioTrack {
        let input: AVAssetWriterInput
        let format: CMAudioFormatDescription
        let sound: ShareVideoSound
    }

    /// 書き出す。`@concurrent` でメインスレッドの外で動かす（このプロジェクトは `NonisolatedNonsendingByDefault` が有効で、
    /// 付けないと呼び出し元のメインスレッドで重い描画と書き出しが回り、画面が止まる）。
    @concurrent
    static func write(
        layers: ShareVideoLayers,
        frames: [ShareVideoFrame],
        audio: ShareVideoSound?,
        to url: URL,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws {
        try? FileManager.default.removeItem(at: url)
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let adaptor = try addVideoInput(to: writer)
        let audioTrack = audio.flatMap { addAudioInput(to: writer, sound: $0) }
        guard writer.startWriting() else { throw writer.error ?? ShareVideoError.writingFailed }
        writer.startSession(atSourceTime: .zero)

        var audioCursor = 0
        var audioFinished = audioTrack == nil
        for (index, frame) in frames.enumerated() {
            // 音は映像より少し先まで書いておく（片方だけが進んで書き込みが止まらないように）。
            // 音を渡し終えたらすぐ終わりを伝える（伝えないと、書き出しが音の続きを待って映像を受け付けなくなる）
            if let audioTrack, !audioFinished {
                let target = Int((frame.time + 0.5) * audioTrack.sound.sampleRate)
                try await append(audioTrack, upTo: target, cursor: &audioCursor)
                if audioCursor >= audioTrack.sound.samples.count {
                    audioTrack.input.markAsFinished()
                    audioFinished = true
                }
            }
            try await appendFrame(frame, index: index, layers: layers, adaptor: adaptor)
            progress(Double(index + 1) / Double(frames.count))
        }
        if let audioTrack, !audioFinished {
            try await append(audioTrack, upTo: audioTrack.sound.samples.count, cursor: &audioCursor)
            audioTrack.input.markAsFinished()
        }
        adaptor.assetWriterInput.markAsFinished()
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? ShareVideoError.writingFailed }
    }

    /// H.264・1080 × 1920 の映像の入力を足し、コマを渡すアダプタを返す。
    private static func addVideoInput(to writer: AVAssetWriter) throws -> AVAssetWriterInputPixelBufferAdaptor {
        let size = ShareVideoLayers.size
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: Int(size.width),
            AVVideoHeightKey: Int(size.height),
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 8_000_000]
        ])
        input.expectsMediaDataInRealTime = false
        guard writer.canAdd(input) else { throw ShareVideoError.writingFailed }
        writer.add(input)
        return AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: Int(size.width),
            kCVPixelBufferHeightKey as String: Int(size.height)
        ])
    }

    /// AAC・モノラルの音の入力を足す。足せないときは nil（無音の動画にする）。
    private static func addAudioInput(to writer: AVAssetWriter, sound: ShareVideoSound) -> AudioTrack? {
        guard !sound.samples.isEmpty, let format = makeAudioFormat(sampleRate: sound.sampleRate) else { return nil }
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: sound.sampleRate,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: 128_000
        ]
        let input = AVAssetWriterInput(mediaType: .audio, outputSettings: settings, sourceFormatHint: format)
        input.expectsMediaDataInRealTime = false
        guard writer.canAdd(input) else { return nil }
        writer.add(input)
        return AudioTrack(input: input, format: format, sound: sound)
    }

    /// `index` 番目のコマ `frame` を描いて足す。
    private static func appendFrame(
        _ frame: ShareVideoFrame,
        index: Int,
        layers: ShareVideoLayers,
        adaptor: AVAssetWriterInputPixelBufferAdaptor
    ) async throws {
        while !adaptor.assetWriterInput.isReadyForMoreMediaData {
            try await Task.sleep(for: .milliseconds(2))
        }
        guard let pool = adaptor.pixelBufferPool else { throw ShareVideoError.writingFailed }
        var buffer: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
        guard let buffer else { throw ShareVideoError.writingFailed }
        draw(frame, layers: layers, into: buffer)
        let time = CMTime(value: CMTimeValue(index), timescale: fps)
        guard adaptor.append(buffer, withPresentationTime: time) else { throw ShareVideoError.writingFailed }
    }

    /// 1 コマを描く。地 → 回した盤面（止まったら強調した盤面）→ 針 → 結果の帯（止まってから大きくなりながら現れる）。
    static func draw(_ frame: ShareVideoFrame, layers: ShareVideoLayers, into buffer: CVPixelBuffer) {
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        let size = ShareVideoLayers.size
        guard let context = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer),
            width: Int(size.width),
            height: Int(size.height),
            bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return }
        // UIKit と同じ左上が原点・y が下向きの座標にする（UIImage.draw がそのまま正しい向きで描ける）
        context.translateBy(x: 0, y: size.height)
        context.scaleBy(x: 1, y: -1)
        UIGraphicsPushContext(context)
        defer { UIGraphicsPopContext() }

        layers.background.draw(in: CGRect(origin: .zero, size: size))

        let side = ShareVideoLayers.wheelSide
        let center = ShareVideoLayers.wheelCenter
        context.saveGState()
        context.translateBy(x: center.x, y: center.y)
        // y が下向きの座標では、正の角度で画面上の時計回りに回る（SwiftUI の rotationEffect と同じ向き）
        context.rotate(by: frame.rotation * .pi / 180)
        let wheel = frame.stopped ? layers.wheelHighlighted : layers.wheel
        wheel.draw(in: CGRect(x: -side / 2, y: -side / 2, width: side, height: side))
        context.restoreGState()

        let pointer = layers.pointer.size
        let pointerRect = CGRect(
            x: center.x - pointer.width / 2,
            y: center.y - side / 2 - pointer.height * 0.32,
            width: pointer.width,
            height: pointer.height
        )
        layers.pointer.draw(in: pointerRect)

        let reveal = frame.reveal
        if reveal > 0 {
            let result = layers.result.size
            // 少し大きく出てから落ち着く（ease-out の行き過ぎ）
            let scale = 0.6 + 0.4 * overshoot(reveal)
            let width = result.width * scale
            let height = result.height * scale
            let origin = CGPoint(x: ShareVideoLayers.resultCenter.x - width / 2, y: ShareVideoLayers.resultCenter.y - height / 2)
            let rect = CGRect(origin: origin, size: CGSize(width: width, height: height))
            layers.result.draw(in: rect, blendMode: .normal, alpha: min(reveal * 2, 1))
        }
    }

    /// 0...1 の進み具合を、終わりで少し行き過ぎてから 1 に戻る曲線に写す（back ease-out）。
    static func overshoot(_ value: Double) -> Double {
        let back = 1.70158
        let shifted = value - 1
        return 1 + (back + 1) * shifted * shifted * shifted + back * shifted * shifted
    }

    /// 音を `target` サンプル目まで、少しずつ足す。
    private static func append(_ track: AudioTrack, upTo target: Int, cursor: inout Int) async throws {
        let chunk = 4_096
        let limit = min(target, track.sound.samples.count)
        while cursor < limit {
            while !track.input.isReadyForMoreMediaData {
                try await Task.sleep(for: .milliseconds(2))
            }
            let end = min(cursor + chunk, limit)
            let buffer = try makeAudioBuffer(
                track.sound.samples[cursor..<end], start: cursor, sampleRate: track.sound.sampleRate, format: track.format
            )
            guard track.input.append(buffer) else { throw ShareVideoError.writingFailed }
            cursor = end
        }
    }

    private static func makeAudioFormat(sampleRate: Double) -> CMAudioFormatDescription? {
        var description = AudioStreamBasicDescription(
            mSampleRate: sampleRate,
            mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked,
            mBytesPerPacket: 4,
            mFramesPerPacket: 1,
            mBytesPerFrame: 4,
            mChannelsPerFrame: 1,
            mBitsPerChannel: 32,
            mReserved: 0
        )
        var format: CMAudioFormatDescription?
        let status = CMAudioFormatDescriptionCreate(
            allocator: kCFAllocatorDefault,
            asbd: &description,
            layoutSize: 0,
            layout: nil,
            magicCookieSize: 0,
            magicCookie: nil,
            extensions: nil,
            formatDescriptionOut: &format
        )
        return status == noErr ? format : nil
    }

    private static func makeAudioBuffer(
        _ samples: ArraySlice<Float>,
        start: Int,
        sampleRate: Double,
        format: CMAudioFormatDescription
    ) throws -> CMSampleBuffer {
        let byteCount = samples.count * MemoryLayout<Float>.size
        var block: CMBlockBuffer?
        guard CMBlockBufferCreateWithMemoryBlock(
            allocator: kCFAllocatorDefault,
            memoryBlock: nil,
            blockLength: byteCount,
            blockAllocator: kCFAllocatorDefault,
            customBlockSource: nil,
            offsetToData: 0,
            dataLength: byteCount,
            flags: kCMBlockBufferAssureMemoryNowFlag,
            blockBufferOut: &block
        ) == noErr, let block else { throw ShareVideoError.writingFailed }
        let copied = samples.withUnsafeBytes { raw -> OSStatus in
            guard let base = raw.baseAddress else { return -1 }
            return CMBlockBufferReplaceDataBytes(with: base, blockBuffer: block, offsetIntoDestination: 0, dataLength: byteCount)
        }
        guard copied == noErr else { throw ShareVideoError.writingFailed }
        var sampleBuffer: CMSampleBuffer?
        guard CMAudioSampleBufferCreateReadyWithPacketDescriptions(
            allocator: kCFAllocatorDefault,
            dataBuffer: block,
            formatDescription: format,
            sampleCount: samples.count,
            presentationTimeStamp: CMTime(value: CMTimeValue(start), timescale: CMTimeScale(sampleRate)),
            packetDescriptions: nil,
            sampleBufferOut: &sampleBuffer
        ) == noErr, let sampleBuffer else { throw ShareVideoError.writingFailed }
        return sampleBuffer
    }
}

/// 共有シート（`UIActivityViewController`）をいちばん手前の画面から出す。動画は作り終わってから渡すので、`ShareLink` ではなくこちらを使う。
@MainActor
enum ActivityPresenter {
    static func present(items: [Any]) {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
            let root = scene.keyWindow?.rootViewController
        else { return }
        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.popoverPresentationController?.sourceView = top.view
        let bounds = top.view.bounds
        controller.popoverPresentationController?.sourceRect = CGRect(origin: CGPoint(x: bounds.midX, y: bounds.midY), size: .zero)
        top.present(controller, animated: true)
    }
}
