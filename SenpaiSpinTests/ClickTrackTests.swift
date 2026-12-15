import Foundation
@testable import SenpaiSpin
import Testing

struct ClickTrackTests {
    @Test("指定の時刻の位置にクリックを足す") func placesClicks() {
        let track = ClickTrack.render(click: [0.5, 0.25], sampleRate: 10, times: [0, 0.3], gain: 1)
        #expect(track == [0.5, 0.25, 0, 0.5, 0.25])
    }

    @Test("重なった部分は足して-1から1に収める") func clipsOverlap() {
        let track = ClickTrack.render(click: [0.8, 0.8], sampleRate: 10, times: [0, 0.1], gain: 1)
        #expect(track == [0.8, 1, 0.8])
    }

    @Test("音量を掛ける") func appliesGain() {
        #expect(ClickTrack.render(click: [1], sampleRate: 1, times: [0], gain: 0.5) == [0.5])
    }

    @Test("時刻かクリックが無ければ空") func emptyInputs() {
        #expect(ClickTrack.render(click: [], sampleRate: 10, times: [0], gain: 1).isEmpty)
        #expect(ClickTrack.render(click: [1], sampleRate: 10, times: [], gain: 1).isEmpty)
    }

    @Test("音源がバンドルにある", arguments: ["click", "chime"])
    func soundIsBundled(name: String) {
        #expect(Bundle.main.url(forResource: name, withExtension: "wav") != nil)
    }
}
