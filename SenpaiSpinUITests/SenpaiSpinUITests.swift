//
//  SenpaiSpinUITests.swift
//  SenpaiSpinUITests
//
//  Created by 村石 拓海 on 2024/05/12.
//

import XCTest

final class SenpaiSpinUITests: XCTestCase {
    override func setUpWithError() throws {
        // UI テストでは失敗した時点で即座に止める
        continueAfterFailure = false
    }

    @MainActor
    func testLaunchShowsWheelAndSpinButton() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.buttons["spin_button"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["wheel"].exists)
    }

    /// スピンを押すと、止まったあとに結果が出る（「視差効果を減らす」でなくても 4.5 秒で止まる）。
    @MainActor
    func testSpinShowsResult() throws {
        let app = XCUIApplication()
        app.launch()

        let spin = app.buttons["spin_button"]
        XCTAssertTrue(spin.waitForExistence(timeout: 5))
        spin.tap()
        XCTAssertTrue(app.descendants(matching: .any)["result"].waitForExistence(timeout: 10))
    }

    /// アプリ内の著作権表示が出ていることを確かめる。
    /// 設定やライセンスの画面へ移したら、その画面を開いてから確かめるように直す（年と名義の中身は Unit テストの AppCopyrightTests で確かめる）
    @MainActor
    func testCopyrightNoticeIsShown() throws {
        let app = XCUIApplication()
        app.launch()

        let notice = app.staticTexts["app_copyright"]
        XCTAssertTrue(notice.waitForExistence(timeout: 5))
        XCTAssertTrue(notice.label.hasPrefix("© "), "著作権表示は © から始める: \(notice.label)")
        XCTAssertTrue(notice.label.hasSuffix(". All rights reserved."), "著作権表示に All rights reserved. を付ける: \(notice.label)")
        XCTAssertTrue(app.staticTexts["app_copyright_description"].exists)
    }
}
