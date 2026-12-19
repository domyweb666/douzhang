import XCTest

/// 暫時的實驗：四種鍵盤避讓寫法各打一次字；另外單獨驗返回後左右滑三趟。不送出任何訊息
extension SupportShots {
    func testProbeNow() { probe("now") }
    func testProbeInner() { probe("inner") }
    func testProbePager() { probe("pager") }
    func testProbePagerSafe() { probe("pagerSafe") }

    private func probe(_ kind: String) {
        mode = "probe"
        app.launchEnvironment["KB_KIND"] = kind
        openSupport(dark: false)
        button("回報新問題").tap()
        sleep(2)
        let field = app.descendants(matching: .any)
            .matching(NSPredicate(format: "elementType IN {49, 52}")).firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        sleep(1)
        field.typeText("第一行\n第二行")
        sleep(1)
        shot(kind.lowercased())
        let note = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'KB '")).firstMatch
        print("SHOTS \(kind)：鍵盤 \(app.keyboards.firstMatch.frame)，輸入框 \(field.frame)，傳送 \(button("傳送").frame)，\(note.exists ? note.label : "沒有數字")")
    }

    /// 深色上一輪滑回設定那一下沒動：不碰鍵盤，單獨來回三趟
    func testSwipesDark() { swipes(dark: true) }
    func testSwipesLight() { swipes(dark: false) }

    private func swipes(dark: Bool) {
        mode = dark ? "swipedark" : "swipelight"
        openSupport(dark: dark)
        app.navigationBars.buttons.firstMatch.tap()
        sleep(2)
        let title = app.staticTexts["設定"].firstMatch
        let start = app.buttons["開始"].firstMatch
        for trip in 1 ... 3 {
            swipe(1, "第 \(trip) 趟往右到主畫面") { onScreen(start) && !onScreen(title) }
            swipe(-1, "第 \(trip) 趟往左回設定") { onScreen(title) && !onScreen(start) }
            print("SHOTS \(mode)：第 \(trip) 趟完成")
        }
    }

    private func openSupport(dark: Bool) {
        continueAfterFailure = false
        app.launchEnvironment["DOUZHANG_PAGE"] = "settings"
        app.launchArguments = [
            "-appearance", dark ? "dark" : "light",
            "-AppleLanguages", "(zh-Hant)", "-AppleLocale", "zh_TW",
        ]
        app.launch()
        waitUntil("開在設定頁") { onScreen(app.staticTexts["設定"].firstMatch) }
        sleep(1)
        let row = button("支援對話")
        var tries = 0
        while !(row.exists && row.isHittable && row.frame.midY < app.frame.height * 0.75), tries < 40 {
            app.swipeUp(velocity: .slow)
            tries += 1
        }
        row.tap()
        XCTAssertTrue(button("回報新問題").waitForExistence(timeout: 5))
        sleep(1)
    }
}
