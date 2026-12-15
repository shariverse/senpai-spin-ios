import AVFoundation
import Foundation
@testable import SenpaiSpin
import Testing

@MainActor
struct ShareVideoTests {
    private let timeline = ShareVideoTimeline(endRotation: 3_000, distance: 2_200)

    @Test("約7秒・30fpsで止まった角度で終わる") func timelineShape() {
        #expect(ShareVideoTimeline.fps == 30)
        #expect(Int(ShareVideoWriter.fps) == ShareVideoTimeline.fps)
        #expect(abs(timeline.duration - 7) < 0.01)
        #expect(timeline.frameCount == 210)
        #expect(timeline.rotation(at: 0) == 800)
        #expect(timeline.rotation(at: timeline.stopTime) == 3_000)
        #expect(timeline.rotation(at: timeline.duration) == 3_000)
        #expect(!timeline.isStopped(at: timeline.stopTime - 0.01))
        #expect(timeline.isStopped(at: timeline.stopTime))
    }

    @Test("結果の帯は止まってから現れる") func revealAfterStop() {
        #expect(timeline.revealProgress(at: timeline.stopTime - 0.1) == 0)
        #expect(abs(timeline.revealProgress(at: timeline.stopTime + ShareVideoTimeline.revealDuration / 2) - 0.5) < 1e-9)
        #expect(timeline.revealProgress(at: timeline.duration) == 1)
    }

    @Test("回り方が1周未満なら5周回す") func shortDistanceSpinsFiveTurns() {
        let short = ShareVideoTimeline(endRotation: 100, distance: 30)
        #expect(short.motion.to - short.motion.from == 1_800)
    }

    @Test("回転音は回し始めの分だけずらした境目の時刻") func clickTimesAreShifted() {
        let layout = SliceLayout(weights: [3, 2, 2, 1, 1])
        let raw = timeline.motion.boundaryCrossings(layout: layout, minInterval: Config.clickMinInterval)
        #expect(timeline.clickTimes(layout: layout) == raw.map { $0 + ShareVideoTimeline.leadIn })
    }

    @Test("コマの値は時間割と同じ") func framesMatchTimeline() {
        let frames = timeline.frames
        #expect(frames.count == timeline.frameCount)
        #expect(frames.last?.stopped == true)
        #expect(frames.last?.reveal == 1)
        #expect(frames.first?.rotation == timeline.rotation(at: 0))
    }

    @Test("音は動画の長さで止まった時刻に決まり音を重ねる") func mixesAudio() {
        let mixed = ShareVideoAudio.mix(
            click: [0.5], chime: [0.4, 0.4], sampleRate: 10, clickTimes: [0.2], chimeTime: 0.5, duration: 1
        )
        #expect(mixed.count == 10)
        #expect(mixed[2] == 0.5 * Config.clickGain)
        #expect(mixed[5] == 0.4 * Config.chimeGain)
        #expect(mixed[6] == 0.4 * Config.chimeGain)
        #expect(mixed[0] == 0)
    }

    @Test("動画を書き出すと1080×1920・約7秒で映像と音がある", .timeLimit(.minutes(2)))
    func rendersVideo() async throws {
        let roster = Roster(template: .senpaiKohai, tierNames: ["先輩", "同期", "後輩"], task: "幹事")
        let layout = SliceLayout(entries: roster.entries)
        let index = 1
        let rotation = 360 * 8 + 360 - (layout.startAngle(at: index) + layout.sweep(at: index) * 0.5)
        let url = try await ShareVideoRenderer.render(
            roster: roster,
            outcome: SpinOutcome(index: index, entry: roster.entries[index]),
            endRotation: rotation,
            spinDistance: 2_000
        ) { _ in }
        let asset = AVURLAsset(url: url)
        let duration = try await asset.load(.duration).seconds
        #expect(abs(duration - 7) < 0.2)
        let video = try #require(try await asset.loadTracks(withMediaType: .video).first)
        let size = try await video.load(.naturalSize)
        #expect(size == CGSize(width: 1_080, height: 1_920))
        #expect(try await !asset.loadTracks(withMediaType: .audio).isEmpty)
        print("SHARE_VIDEO_PATH=\(url.path)")

        // 次の動画を作る前に、前の動画は消す
        ShareVideoRenderer.removeOldVideos()
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }
}
