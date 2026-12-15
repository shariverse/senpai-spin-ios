import AVFAudio

/// スピンの回転音（クリック）と決まり音（チャイム）を鳴らす（SPEC §5.3）。前身のアプリの仕組みを、うなりを除いて移したもの。
///
/// 回転音は、境目を越える時刻（`HomeModel.clickTimes`）にクリックを重ねた 1 本の波形（`ClickTrack`）に焼いてから一度に流す
/// （1 発ずつタイマーで鳴らすとリズムが揺れるため）。音源は `Resources/Sounds` の `click.wav` / `chime.wav`。
/// `AVAudioSession` は `.ambient` で、消音スイッチに従い、ほかのアプリの音も止めない。
@MainActor
final class SpinSoundPlayer {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let chimePlayer = AVAudioPlayerNode()
    private var click: (samples: [Float], format: AVAudioFormat)?
    private var chime: AVAudioPCMBuffer?
    private var sessionSetup: Task<Bool, Never>?
    /// 再生の世代。新しい再生・停止で進め、準備を待っている古い再生を取り消す。
    private var generation = 0
    private var chimeGeneration = 0

    /// 音源を読み込み、オーディオセッションを準備する。何度呼んでもよい。
    func prepare() {
        if click == nil, let loaded = loadSound(named: "click") {
            click = loaded
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: loaded.format)
        }
        if chime == nil, let loaded = loadSound(named: "chime"), let buffer = makeBuffer(loaded.samples, format: loaded.format) {
            chime = buffer
            engine.attach(chimePlayer)
            engine.connect(chimePlayer, to: engine.mainMixerNode, format: loaded.format)
            chimePlayer.volume = Config.chimeGain
        }
        // 前回の準備に失敗していれば nil に戻してあるので、ここでやり直す
        guard sessionSetup == nil else { return }
        sessionSetup = Task.detached(priority: .utility) {
            let session = AVAudioSession.sharedInstance()
            do {
                // 消音（マナー）スイッチに従い、ほかのアプリで鳴っている音も止めない
                try session.setCategory(.ambient, mode: .default)
                try session.setActive(true)
                return true
            } catch {
                return false
            }
        }
    }

    /// 指で盤面を動かしていて境目を越えたとき、回転音を 1 回だけ鳴らす（準備を待った分遅れても鳴らす）。
    func playClick() {
        play(at: [0], keepsLate: true)
    }

    /// 開始からの秒 `times` に回転音を鳴らす。前の回転音は止めて差し替える。
    func play(at times: [TimeInterval]) {
        play(at: times, keepsLate: false)
    }

    /// `keepsLate` なら、準備を待って過ぎた時刻も捨てずにすぐ鳴らす。
    private func play(at times: [TimeInterval], keepsLate: Bool) {
        prepare()
        guard !times.isEmpty, let click, let sessionSetup else { return }
        generation += 1
        let current = generation
        let requested = ContinuousClock.now
        Task { [weak self] in
            // セッションの準備が済むまでエンジンは起動しない。失敗していれば鳴らさず、次の再生で準備し直す
            let ready = await sessionSetup.value
            guard let self else { return }
            if !ready, self.sessionSetup == sessionSetup { self.sessionSetup = nil }
            guard ready, self.generation == current else { return }
            // 待った分だけ遅れて鳴り始めるので、時刻をずらして過ぎたものは捨てる（盤面と時刻をそろえる）
            let waited = requested.duration(to: .now) / .seconds(1)
            let shifted = times.map { $0 - waited }
            let remaining = keepsLate ? shifted.map { max($0, 0) } : shifted.filter { $0 >= 0 }
            self.startClicks(remaining, click: click)
        }
    }

    /// 決まり音を鳴らす。回転音は止めない（別の再生ノード）。
    func playChime() {
        prepare()
        guard let chime, let sessionSetup else { return }
        chimeGeneration += 1
        let current = chimeGeneration
        Task { [weak self] in
            let ready = await sessionSetup.value
            guard let self else { return }
            if !ready, self.sessionSetup == sessionSetup { self.sessionSetup = nil }
            guard ready, self.chimeGeneration == current else { return }
            self.startChime(chime)
        }
    }

    /// 決まり音を流す。非同期の文脈から `scheduleBuffer(_:at:)` を呼ぶと完了を待つ async 版が選ばれるので、同期のメソッドに分ける。
    private func startChime(_ chime: AVAudioPCMBuffer) {
        guard startEngine() else { return }
        chimePlayer.stop()
        chimePlayer.scheduleBuffer(chime, at: nil)
        chimePlayer.play()
    }

    /// すべての音を止める（画面を離れたとき）。準備を待っている再生も取り消す。
    func stop() {
        generation += 1
        chimeGeneration += 1
        guard click != nil || chime != nil else { return }
        player.stop()
        chimePlayer.stop()
        engine.stop()
    }

    private func startClicks(_ times: [TimeInterval], click: (samples: [Float], format: AVAudioFormat)) {
        guard !times.isEmpty else { return }
        let track = ClickTrack.render(click: click.samples, sampleRate: click.format.sampleRate, times: times, gain: Config.clickGain)
        guard let buffer = makeBuffer(track, format: click.format), startEngine() else { return }
        player.stop()
        player.scheduleBuffer(buffer, at: nil)
        player.play()
    }

    /// 中断（電話・ほかのアプリ）のあとはエンジンが止まっているので、鳴らすたびに確かめて起動する。
    private func startEngine() -> Bool {
        engine.isRunning || (try? engine.start()) != nil
    }

    private func loadSound(named name: String) -> (samples: [Float], format: AVAudioFormat)? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav"),
              let file = try? AVAudioFile(forReading: url),
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: buffer)) != nil,
              let channel = buffer.floatChannelData?.pointee
        else { return nil }
        return (Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength))), file.processingFormat)
    }

    private func makeBuffer(_ samples: [Float], format: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard !samples.isEmpty,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?.pointee
        else { return nil }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { source in
            guard let base = source.baseAddress else { return }
            channel.update(from: base, count: samples.count)
        }
        return buffer
    }
}
