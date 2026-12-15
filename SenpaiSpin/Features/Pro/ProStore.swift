import Foundation
import Observation
import StoreKit

/// 買い切りの Pro（SPEC §10.1）。StoreKit 2 で、商品の読み込み・購入・復元・購入状態の確認を受け持つ。
/// 購入状態は `Transaction.currentEntitlements` から決め、ほかの端末での購入・返金・家族共有などの変化は `Transaction.updates` で反映する。
/// 重み・テンプレート・共有は無料のまま（課金の壁に入れない）。
@MainActor
@Observable
final class ProStore {
    /// App Store Connect の非消耗型の製品 ID。
    static let productID = "jp.shilokuma.SenpaiSpin.pro"

    /// 購入の結果。
    enum PurchaseResult: Equatable {
        case purchased
        case cancelled
        /// 承認待ち（ペアレンタルコントロールなど）。
        case pending
        case failed
    }

    private(set) var product: Product?
    private(set) var isPro = false
    private(set) var purchasing = false
    /// 商品を読み込もうとしたか（読めなかったときに「今は購入できません」を出すため）。
    private(set) var loaded = false

    @ObservationIgnored private var updates: Task<Void, Never>?

    /// `listensForUpdates` が true なら、購入状態の変化（`Transaction.updates`）を聞き続ける。
    init(listensForUpdates: Bool = true) {
        guard listensForUpdates else { return }
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                await self?.handle(result)
            }
        }
    }

    /// 商品と購入状態を読み込む。
    func load() async {
        product = try? await Product.products(for: [Self.productID]).first
        loaded = true
        await refresh()
    }

    /// 購入状態を `Transaction.currentEntitlements` から読み直す。
    func refresh() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case let .verified(transaction) = result, Self.grants(transaction) {
                owned = true
            }
        }
        isPro = owned
    }

    /// 購入する。
    func purchase() async -> PurchaseResult {
        guard let product, !purchasing else { return .failed }
        purchasing = true
        defer { purchasing = false }
        do {
            switch try await product.purchase() {
            case let .success(verification):
                guard case let .verified(transaction) = verification else { return .failed }
                await transaction.finish()
                isPro = Self.grants(transaction)
                return isPro ? .purchased : .failed
            case .userCancelled:
                return .cancelled
            case .pending:
                return .pending
            @unknown default:
                return .failed
            }
        } catch {
            return .failed
        }
    }

    /// 購入を復元する（App Store と同期してから購入状態を読み直す）。
    func restore() async {
        try? await AppStore.sync()
        await refresh()
    }

    private func handle(_ result: VerificationResult<Transaction>) async {
        guard case let .verified(transaction) = result else { return }
        await transaction.finish()
        await refresh()
    }

    /// この取引が Pro を与えるか（Pro の製品で、返金・取り消しされていない）。
    private static func grants(_ transaction: Transaction) -> Bool {
        transaction.productID == productID && transaction.revocationDate == nil
    }
}
