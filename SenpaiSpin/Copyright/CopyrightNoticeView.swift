//
//  CopyrightNoticeView.swift
//  SenpaiSpin
//

import SwiftUI

/// アプリ内の著作権表示（年と名義、無断で複製などができないことの説明）。
///
/// 設定画面（`SettingsSheet`）の「著作権」に置いている（UI テストの `testCopyrightNoticeIsShown` は設定画面を開いて確かめる）。
/// 表示を消すと、複製されたときに権利を示しにくくなるので消さない
struct CopyrightNoticeView: View {
    var body: some View {
        VStack(spacing: 4) {
            Text(verbatim: AppCopyright.allRightsReserved)
                .font(Theme.Typography.font(.footnote))
                .foregroundStyle(Theme.ink)
                .accessibilityIdentifier("app_copyright")

            // swiftlint:disable:next line_length
            Text("The program, artwork, and text of this app are protected by copyright. They may not be copied, modified, or redistributed without permission.")
                .font(Theme.Typography.font(.caption2))
                .foregroundStyle(Theme.subInk)
                .accessibilityIdentifier("app_copyright_description")
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    CopyrightNoticeView()
        .padding()
}
