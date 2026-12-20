import XCTest

/// 暫時的：三頁裡每個會叫出鍵盤的地方各開一次，截圖並印出輸入框與鍵盤的位置。1.1.0 與 1.0.0 各跑一遍來比
final class InputShots: XCTestCase {
    private let app = XCUIApplication()
    private let build = ProcessInfo.processInfo.environment["BUILD_TAG"] ?? "?"

    func testHomeDoing() {
        launch("doing", page: "home")
        tap("在做什麼")
        measure("home-doing")
    }

    func testHomeNewTag() {
        launch("hometag", page: "home")
        tap("標籤")
        tap("＋ 新標籤")
        app.textFields.firstMatch.tap()
        measure("home-tag")
    }

    func testFocusNote() {
        launch("note", page: "home")
        tap("記一筆")
        tap("冒出念頭")
        app.textFields.firstMatch.tap()
        measure("focus-note")
    }

    func testFocusVoid() {
        launch("void", page: "home")
        tap("結束這顆")
        tap("作廢這顆")
        measure("focus-void")
    }

    func testRackWords() {
        app.launchEnvironment["DOUZHANG_RACK"] = "day"
        launch("rack", page: "rack")
        sleep(4)
        tap("，10 分", exact: false)
        tap("沒留話", exact: false)
        measure("rack-words")
        tap("專注筆記")
        measure("rack-notebook")
    }

    func testSettingsTag() {
        launch("settingstag", page: "settings")
        tap("工作，", exact: false)
        app.textFields.firstMatch.tap()
        measure("settings-tag")
    }

    /// 進過支援對話、打過字再出來，設定自己的輸入處要跟沒進過一樣（1.0.0 沒有支援對話，跳過）
    func testSettingsTagAfterSupport() throws {
        try XCTSkipIf(build == "old")
        launch("settingstagafter", page: "settings")
        let row = find("支援對話", exact: false)
        var tries = 0
        while !(row.exists && row.isHittable && row.frame.midY < app.frame.height * 0.75), tries < 40 {
            app.swipeUp(velocity: .slow)
            tries += 1
        }
        row.tap()
        tap("回報新問題", exact: false)
        sleep(1)
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "elementType IN {49, 52}")).firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        for _ in 1 ... 2 {
            app.navigationBars.buttons.firstMatch.tap()
            sleep(2)
        }
        let tag = find("工作，", exact: false)
        while !(tag.exists && tag.isHittable), tries < 80 {
            app.swipeDown(velocity: .slow)
            tries += 1
        }
        tag.tap()
        app.textFields.firstMatch.tap()
        measure("settings-tag-after-support")
    }

    private func launch(_ state: String, page: String) {
        continueAfterFailure = false
        let states = ProcessInfo.processInfo.environment["STATES"] ?? ""
        app.launchEnvironment["DOUZHANG_DATA_DIR"] = states + "/" + state
        app.launchEnvironment["DOUZHANG_PAGE"] = page
        app.launchArguments = [
            "-appearance", "light", "-AppleLanguages", "(zh-Hant)", "-AppleLocale", "zh_TW",
        ]
        app.launch()
        sleep(3)
    }

    private func find(_ label: String, exact: Bool = true) -> XCUIElement {
        let rule = exact ? "label == %@" : "label CONTAINS %@"
        return app.buttons.matching(NSPredicate(format: rule, label)).firstMatch
    }

    private func tap(_ label: String, exact: Bool = true) {
        let target = find(label, exact: exact)
        if !target.waitForExistence(timeout: 8) { shot("missing") }
        XCTAssertTrue(target.exists, "找不到「\(label)」")
        target.tap()
        sleep(2)
    }

    private func shot(_ name: String) {
        let item = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        item.name = "\(build)-\(name)"
        item.lifetime = .keepAlways
        add(item)
    }

    private func measure(_ name: String) {
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.waitForExistence(timeout: 8), "\(name) 沒有鍵盤")
        sleep(2)
        shot(name)
        let field = app.descendants(matching: .any)
            .matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        print("INPUT \(name)|\(build)|輸入框 \(field.frame)|鍵盤 \(keyboard.frame)")
    }
}
