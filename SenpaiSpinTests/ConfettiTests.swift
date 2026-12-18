@testable import SenpaiSpin
import Testing

struct ConfettiTests {
    @Test("同じ種なら同じ粒、違う種なら違う粒") func deterministic() {
        let first = Confetti.pieces(seed: 7, colors: 6)
        let again = Confetti.pieces(seed: 7, colors: 6)
        #expect(first == again)
        #expect(first != Confetti.pieces(seed: 8, colors: 6))
        #expect(first.count == Confetti.count)
    }

    @Test("粒は範囲の中から出て、色は立場の色の番号") func piecesAreInRange() {
        for piece in Confetti.pieces(seed: 3, colors: 4) {
            #expect((0..<1).contains(piece.startX))
            #expect((0..<4).contains(piece.colorIndex))
            #expect(piece.delay >= 0 && piece.delay < 0.35)
            #expect(piece.speed > 0)
        }
    }

    @Test("出てくる前と消えたあとは描かない") func hiddenOutsideDuration() throws {
        let piece = try #require(Confetti.pieces(seed: 1, colors: 6).max { $0.delay < $1.delay })
        #expect(Confetti.state(of: piece, at: piece.delay - 0.01) == nil)
        #expect(Confetti.state(of: piece, at: piece.delay) != nil)
        #expect(Confetti.state(of: piece, at: Confetti.duration) == nil)
    }

    @Test("落ちていき、終わりに薄くなる") func fallsAndFades() throws {
        let piece = try #require(Confetti.pieces(seed: 2, colors: 6).first)
        let early = try #require(Confetti.state(of: piece, at: piece.delay + 0.1))
        let late = try #require(Confetti.state(of: piece, at: piece.delay + 0.8))
        #expect(late.y > early.y)
        #expect(early.opacity == 1)
        let fading = try #require(Confetti.state(of: piece, at: Confetti.duration - 0.1))
        #expect(fading.opacity < 1 && fading.opacity > 0)
    }

    @Test("結果の演出の保存の鍵はリリース後に変えない") func keyIsStable() {
        #expect(Config.effectsEnabledKey == "effectsEnabled")
    }
}
