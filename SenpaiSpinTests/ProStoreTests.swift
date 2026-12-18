import Foundation
@testable import SenpaiSpin
import StoreKitTest
import Testing

/// StoreKit の設定ファイル（リポジトリ直下の `SenpaiSpin.storekit`）で、商品の読み込みを確かめる。StoreKit の状態を共有するので、順に流す。
/// 購入は単体テストの中では確認の画面を出す場所が無く、待ち続けるので、アプリ（スキームが同じ設定ファイルを読む）と TestFlight で確かめる。
@MainActor
@Suite(.serialized)
struct ProStoreTests {
    private func makeSession() throws -> SKTestSession {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("SenpaiSpin.storekit")
        let session = try SKTestSession(contentsOf: url)
        session.disableDialogs = true
        session.clearTransactions()
        return session
    }

    @Test("Proの商品を読み込み、買っていなければProでない") func loadsProduct() async throws {
        let session = try makeSession()
        let store = ProStore(listensForUpdates: false)
        await store.load()
        #expect(store.loaded)
        #expect(store.product?.id == ProStore.productID)
        #expect(!store.isPro)
        session.clearTransactions()
    }

    @Test("商品が読めないうちは買えない") func cannotPurchaseWithoutProduct() async {
        let store = ProStore(listensForUpdates: false)
        #expect(await store.purchase() == .failed)
        #expect(!store.isPro)
    }
}
