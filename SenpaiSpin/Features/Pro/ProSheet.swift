import StoreKit
import SwiftUI

/// Pro の画面（SPEC §10.1）。できること・価格・購入・購入の復元。買ったあとはお礼を出す。
struct ProSheet: View {
    @Environment(ProStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var message: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    header
                    VStack(alignment: .leading, spacing: 16) {
                        benefit(L10n.proBenefitNoAds, L10n.proBenefitNoAdsDetail, symbol: "rectangle.slash")
                        benefit(L10n.proBenefitGroups, L10n.proBenefitGroupsDetail, symbol: "person.2.crop.square.stack")
                        benefit(L10n.proBenefitThemes, L10n.proBenefitThemesDetail, symbol: "paintpalette")
                    }
                    .padding(20)
                    .background(RoundedRectangle(cornerRadius: 20).fill(Theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Theme.line, lineWidth: 1))
                    actions
                    Text(L10n.proFreeNote)
                        .font(Theme.Typography.font(.footnote))
                        .foregroundStyle(Theme.subInk)
                        .multilineTextAlignment(.center)
                }
                .padding(Theme.Layout.screenPadding)
                .frame(maxWidth: Theme.Layout.contentMaxWidth)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.paper)
            .navigationTitle(L10n.proTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(L10n.proTitle)
                        .font(Theme.Typography.font(.headline))
                        .foregroundStyle(Theme.ink)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.done) { dismiss() }
                        .font(Theme.Typography.barButton)
                        .accessibilityIdentifier("pro_done")
                }
            }
            .task { if store.product == nil { await store.load() } }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text(verbatim: "PRO")
                .font(Theme.Typography.fixed(size: 22, weight: .black))
                .foregroundStyle(Theme.onShu)
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(Capsule().fill(Theme.shu))
                .accessibilityHidden(true)
            Text(L10n.proTitle)
                .font(Theme.Typography.font(.title2, weight: .black))
                .foregroundStyle(Theme.ink)
            Text(store.isPro ? L10n.proOwned : L10n.proSubtitle)
                .font(Theme.Typography.font(.subheadline))
                .foregroundStyle(Theme.subInk)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }

    private func benefit(_ title: String, _ detail: String, symbol: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(Theme.shuText)
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Theme.Typography.font(.body, weight: .bold))
                    .foregroundStyle(Theme.ink)
                Text(detail)
                    .font(Theme.Typography.font(.footnote))
                    .foregroundStyle(Theme.subInk)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var actions: some View {
        VStack(spacing: 12) {
            if !store.isPro {
                if let product = store.product {
                    Button { buy() } label: {
                        Text(L10n.proBuy(product.displayPrice))
                            .font(Theme.Typography.font(.title3, weight: .black))
                            .foregroundStyle(Theme.onShu)
                            .frame(maxWidth: .infinity, minHeight: Theme.Layout.spinButtonHeight)
                            .background(Capsule().fill(Theme.shu))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(store.purchasing)
                    .accessibilityIdentifier("pro_buy")
                } else if store.loaded {
                    Text(L10n.proUnavailable)
                        .font(Theme.Typography.font(.subheadline))
                        .foregroundStyle(Theme.subInk)
                        .multilineTextAlignment(.center)
                } else {
                    ProgressView()
                }
                Button(L10n.proRestore) { restore() }
                    .font(Theme.Typography.font(.subheadline, weight: .bold))
                    .foregroundStyle(Theme.shuText)
                    .accessibilityIdentifier("pro_restore")
            }
            if let message {
                Text(message)
                    .font(Theme.Typography.font(.footnote))
                    .foregroundStyle(Theme.shuText)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private func buy() {
        message = nil
        Task {
            switch await store.purchase() {
            case .purchased, .cancelled: break
            case .pending: message = L10n.proPending
            case .failed: message = L10n.proFailed
            }
        }
    }

    private func restore() {
        message = nil
        Task { await store.restore() }
    }
}
