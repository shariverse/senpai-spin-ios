//
//  SenpaiSpin.swift
//  SenpaiSpin
//
//  Created by 村石 拓海 on 2024/05/12.
//

import SwiftUI

@main
struct SenpaiSpin: App {
    /// 外観のモード（設定の「外観」）。未設定・読めない値は自動（端末の外観に従う）。
    @AppStorage(Config.appearanceModeKey) private var appearanceMode = AppearanceMode.default
    /// ホーム画面の状態。アプリの間ずっと 1 つだけ持つ。撮影モードでは保存しない
    @State private var homeModel = ScreenshotDemo.isEnabled
        ? HomeModel(roster: Roster(template: .starter, tierNames: L10n.tierNames(for: .starter)))
        : HomeModel(store: RosterStore())

    var body: some Scene {
        WindowGroup {
            rootView
                .appTypography()
                .appAppearance(appearanceMode)
        }
    }

    /// 撮影モード（ScreenshotDemo）のときは、撮る画面を開く
    @ViewBuilder private var rootView: some View {
        switch ScreenshotDemo.scene {
        case .home, nil:
            HomeScreen(model: homeModel)
        }
    }
}
