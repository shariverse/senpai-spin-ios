//
//  SenpaiSpin.swift
//  SenpaiSpin
//
//  Created by 村石 拓海 on 2024/05/12.
//

import SwiftUI
import UIKit

@main
struct SenpaiSpin: App {
    /// 外観のモード（設定の「外観」）。未設定・読めない値は自動（端末の外観に従う）。
    @AppStorage(Config.appearanceModeKey) private var appearanceMode = AppearanceMode.default
    /// ホーム画面の状態。アプリの間ずっと 1 つだけ持つ。撮影モードでは保存しない
    @State private var homeModel = ScreenshotDemo.isEnabled
        ? HomeModel(roster: Roster(template: .starter, tierNames: L10n.tierNames(for: .starter)))
        : HomeModel(store: RosterStore())
    /// 名前を付けたグループ。撮影モードでは保存しない
    @State private var groupsModel = ScreenshotDemo.isEnabled ? GroupsModel() : GroupsModel(store: GroupStore())
    /// 買い切りの Pro の購入状態。撮影モードでは App Store に問い合わせない
    @State private var proStore = ProStore(listensForUpdates: !ScreenshotDemo.isEnabled)
    /// 広告の同意（EEA・英国・スイスなどで UMP の同意の画面を出す）
    @State private var adConsent = AdConsent()
    /// 盤面のテーマ（設定の値。標準以外は Pro のときだけ効く）
    @AppStorage(Config.wheelThemeKey) private var wheelTheme = WheelTheme.default.rawValue

    init() {
        // 分割の選択肢（向き・差のつけ方）の文字も同梱の書体にする（SwiftUI の `.font` は効かない）
        let segmented = UISegmentedControl.appearance()
        segmented.setTitleTextAttributes([.font: Theme.Typography.uiFont(size: 13, weight: .regular)], for: .normal)
        segmented.setTitleTextAttributes([.font: Theme.Typography.uiFont(size: 13, weight: .bold)], for: .selected)
    }

    var body: some Scene {
        WindowGroup {
            rootView
                .appTypography()
                .appAppearance(appearanceMode)
                .environment(proStore)
                .environment(adConsent)
                .environment(\.wheelTheme, proStore.isPro ? WheelTheme(storedValue: wheelTheme) : .standard)
                .task {
                    guard !ScreenshotDemo.isEnabled else { return }
                    await proStore.load()
                    // 広告を出す利用者（Pro でない）にだけ、Pro の状態を読んでから広告の同意を求める
                    if AdPolicy.servesAds(isPro: proStore.isPro, screenshotMode: false, unitID: AdPolicy.bannerUnitID) {
                        await adConsent.gatherIfNeeded()
                    }
                }
                .onChange(of: proStore.isPro, initial: true) { _, isPro in
                    groupsModel.isPro = isPro
                }
        }
    }

    /// 撮影モード（ScreenshotDemo）のときは、撮る画面を開く
    @ViewBuilder private var rootView: some View {
        switch ScreenshotDemo.scene {
        case .home, nil:
            HomeScreen(model: homeModel, groups: groupsModel)
        }
    }
}
