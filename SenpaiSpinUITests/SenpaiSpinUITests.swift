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

    /// 前回のテストで編集した参加者が残らないよう、保存しない撮影モード（最初のテンプレート）で起動する。
    @MainActor
    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-screenshot-demo", "-screenshot-scene", "home"]
        app.launch()
        return app
    }

    /// `element` が出るまで上へスクロールする（`List` は画面外の行を作らないため）。
    /// 盤面の上のドラッグは盤面を回すので、画面の下の方（盤面の外）から指を動かす。
    @MainActor
    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication, maxSwipes: Int = 8) {
        var swipes = 0
        while !element.exists && swipes < maxSwipes {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.88))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4))
            start.press(forDuration: 0.05, thenDragTo: end)
            swipes += 1
        }
    }

    @MainActor
    func testLaunchShowsWheelAndSpinButton() throws {
        let app = launchApp()

        XCTAssertTrue(app.buttons["spin_button"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["wheel"].exists)
    }

    /// スピンを押すと、止まったあとに結果が出る（4.5 秒で止まる）。
    @MainActor
    func testSpinShowsResult() throws {
        let app = launchApp()

        let spin = app.buttons["spin_button"]
        XCTAssertTrue(spin.waitForExistence(timeout: 5))
        spin.tap()
        XCTAssertTrue(app.descendants(matching: .any)["result"].waitForExistence(timeout: 10))
    }

    /// 参加者を足して名前を入れ、立場を足せる。
    @MainActor
    func testEditMembersAndTiers() throws {
        let app = launchApp()

        let addSenpai = app.buttons["add_member_0"]
        scrollTo(addSenpai, in: app)
        XCTAssertTrue(addSenpai.waitForExistence(timeout: 5))
        addSenpai.tap()

        let firstName = app.textFields.element(boundBy: 0)
        XCTAssertTrue(firstName.waitForExistence(timeout: 5))
        firstName.tap()
        firstName.typeText("Tanaka\n")
        XCTAssertEqual(firstName.value as? String, "Tanaka")

        let editTiers = app.buttons["edit_tiers"]
        scrollTo(editTiers, in: app)
        editTiers.tap()
        let addTier = app.buttons["add_tier"]
        XCTAssertTrue(addTier.waitForExistence(timeout: 5))
        addTier.tap()
        app.buttons["tier_editor_done"].tap()

        let addFourth = app.buttons["add_member_3"]
        scrollTo(addFourth, in: app)
        XCTAssertTrue(addFourth.waitForExistence(timeout: 5))
    }

    /// 当たりやすい側を変えるとルールの 1 文が変わり、押すと内訳が出る。お題を入れて回すと結果が出る。
    @MainActor
    func testRuleAndTask() throws {
        let app = launchApp()

        let capsule = app.buttons["rule_capsule"]
        XCTAssertTrue(capsule.waitForExistence(timeout: 5))
        let before = capsule.label

        let direction = app.segmentedControls["direction_picker"]
        scrollTo(direction, in: app)
        XCTAssertTrue(direction.waitForExistence(timeout: 5))
        direction.buttons.element(boundBy: 1).tap()

        let task = app.textFields["task_field"]
        XCTAssertTrue(task.exists)
        task.tap()
        task.typeText("Organizer\n")

        // 上に戻す。盤面の上のドラッグは盤面を回し、入力中の入力欄の上のスワイプは文字の選択になる
        // （日本語のキーボードは改行で閉じない）ので、スピンのボタンの上から下へ指を動かす
        let spinButton = app.buttons["spin_button"]
        var swipes = 0
        while !capsule.isHittable && swipes < 4 {
            let start = spinButton.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
            swipes += 1
        }
        XCTAssertTrue(capsule.waitForExistence(timeout: 5))
        XCTAssertNotEqual(capsule.label, before)
        capsule.tap()
        let done = app.buttons["breakdown_done"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        done.tap()

        spinButton.tap()
        XCTAssertTrue(app.descendants(matching: .any)["result"].waitForExistence(timeout: 12))
    }

    /// 結果のあとに当たった人を外し、次のお題で続けて回すと、決まったことの一覧が出る。
    @MainActor
    func testExcludeWinnerAndDecideNext() throws {
        let app = launchApp()

        let spin = app.buttons["spin_button"]
        XCTAssertTrue(spin.waitForExistence(timeout: 5))
        spin.tap()
        let exclude = app.buttons["exclude_and_next"]
        XCTAssertTrue(exclude.waitForExistence(timeout: 10))
        exclude.tap()

        let next = app.buttons["next_task_spin"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        next.tap()
        // 2 回目の結果が出てから、決まったことの一覧を探す（結果の下にあり、画面の外のことがある）
        XCTAssertTrue(app.buttons["exclude_and_next"].waitForExistence(timeout: 12))
        let decisions = app.descendants(matching: .any)["decisions"]
        scrollTo(decisions, in: app)
        XCTAssertTrue(decisions.waitForExistence(timeout: 5))
    }

    /// 盤面を指で勢いよく回すと、スピンして結果が出る。
    @MainActor
    func testFlickSpinsWheel() throws {
        let app = launchApp()

        let wheel = app.descendants(matching: .any)["wheel"]
        XCTAssertTrue(wheel.waitForExistence(timeout: 5))
        // 中心を通らないよう、上から右へ円をなぞるように速く動かす
        let start = wheel.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15))
        let end = wheel.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5))
        start.press(forDuration: 0.01, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: 0)
        XCTAssertTrue(app.descendants(matching: .any)["result"].waitForExistence(timeout: 12))
    }

    /// 今のメンバーをグループとして保存し、一覧から読み込める。
    @MainActor
    func testSaveAndLoadGroup() throws {
        let app = launchApp()

        let open = app.buttons["groups_button"]
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        open.tap()
        let save = app.buttons["save_group"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        save.tap()
        // アラートのボタンは入れ子で 2 つ見つかるので、最初のものを押す
        let confirm = app.buttons["group_name_save"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()

        let row = app.buttons["group_row"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        let load = app.buttons["load_group_confirm"].firstMatch
        XCTAssertTrue(load.waitForExistence(timeout: 5))
        load.tap()
        XCTAssertTrue(app.buttons["spin_button"].waitForExistence(timeout: 5))
    }

    /// 設定画面から Pro の画面を開ける（買っていなければ、購入の復元がある）。
    @MainActor
    func testSettingsOpensPro() throws {
        let app = launchApp()

        app.buttons["settings_button"].tap()
        let pro = app.buttons["settings_pro"]
        XCTAssertTrue(pro.waitForExistence(timeout: 5))
        pro.tap()
        XCTAssertTrue(app.buttons["pro_restore"].waitForExistence(timeout: 10))
        app.buttons["pro_done"].tap()
    }

    /// 設定画面から同梱の書体のライセンスの全文を開ける。
    @MainActor
    func testSettingsShowsLicense() throws {
        let app = launchApp()

        app.buttons["settings_button"].tap()
        let licenses = app.buttons["licenses_link"]
        scrollTo(licenses, in: app)
        XCTAssertTrue(licenses.waitForExistence(timeout: 5))
        licenses.tap()
        let font = app.buttons["license_font"]
        XCTAssertTrue(font.waitForExistence(timeout: 5))
        font.tap()
        let license = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "SIL OPEN FONT LICENSE")).firstMatch
        XCTAssertTrue(license.waitForExistence(timeout: 5))
    }

    /// 設定画面に著作権表示が出ていることを確かめる（年と名義の中身は Unit テストの AppCopyrightTests で確かめる）。
    @MainActor
    func testCopyrightNoticeIsShown() throws {
        let app = launchApp()

        let settings = app.buttons["settings_button"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()
        let notice = app.staticTexts["app_copyright"]
        scrollTo(notice, in: app)
        XCTAssertTrue(notice.waitForExistence(timeout: 5))
        XCTAssertTrue(notice.label.hasPrefix("© "), "著作権表示は © から始める: \(notice.label)")
        XCTAssertTrue(notice.label.hasSuffix(". All rights reserved."), "著作権表示に All rights reserved. を付ける: \(notice.label)")
        XCTAssertTrue(app.staticTexts["app_copyright_description"].exists)
    }
}
