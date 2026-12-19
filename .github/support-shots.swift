import XCTest

/// 暫時的：走一遍支援對話並截圖，不送出任何訊息
final class SupportShots: XCTestCase {
    let app = XCUIApplication()
    var mode = ""

    func testLight() { walk("light") }
    func testDark() { walk("dark") }
    func testLarge() { walk("large") }

    func shot(_ name: String) {
        let item = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        item.name = "\(mode)-\(name)"
        item.lifetime = .keepAlways
        add(item)
    }

    func button(_ label: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", label)).firstMatch
    }

    /// 三頁都在畫面樹裡，看橫向位置才知道現在停在哪一頁
    func onScreen(_ element: XCUIElement) -> Bool {
        element.exists && element.frame.midX > 0 && element.frame.midX < app.frame.width
    }

    func waitUntil(_ what: String, _ check: () -> Bool) {
        let end = Date().addingTimeInterval(8)
        while !check(), Date() < end { usleep(200_000) }
        if !check() { shot("fail") }
        XCTAssertTrue(check(), what)
    }

    /// 在畫面中段橫著拖，dx 正的往右
    private func drag(_ dx: CGFloat) {
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: dx > 0 ? 0.25 : 0.8, dy: 0.6))
        let to = app.coordinate(withNormalizedOffset: CGVector(dx: dx > 0 ? 0.9 : 0.1, dy: 0.6))
        from.press(forDuration: 0.05, thenDragTo: to)
        sleep(2)
    }

    func swipe(_ dx: CGFloat, _ what: String, _ arrived: () -> Bool) {
        drag(dx)
        if !arrived() {
            shot("missed")
            print("SHOTS \(mode)：\(what) 第一次沒動，再拖一次")
            drag(dx)
        }
        waitUntil(what, arrived)
    }

    private func walk(_ name: String) {
        continueAfterFailure = false
        mode = name
        app.launchEnvironment["DOUZHANG_PAGE"] = "settings"
        app.launchArguments = [
            "-appearance", name == "dark" ? "dark" : "light",
            "-AppleLanguages", "(zh-Hant)", "-AppleLocale", "zh_TW",
        ]
        if name == "large" {
            app.launchArguments += [
                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
            ]
        }
        app.launch()
        let title = app.staticTexts["設定"].firstMatch
        let start = app.buttons["開始"].firstMatch
        waitUntil("開在設定頁") { onScreen(title) }
        sleep(1)

        let row = button("支援對話")
        var tries = 0
        while !(row.exists && row.isHittable && row.frame.midY < app.frame.height * 0.75), tries < 40 {
            app.swipeUp(velocity: .slow)
            tries += 1
        }
        shot("1-settings")
        row.tap()
        let new = button("回報新問題")
        XCTAssertTrue(new.waitForExistence(timeout: 5))
        sleep(2)
        shot("2-list")

        // 推進來時左右滑換頁要鎖住：往左、往右拖都不可以換到主畫面
        // （iOS 26 從內容中間往右拖本來就是返回，所以拖完可能停在清單或設定，兩種都對）
        drag(-1)
        XCTAssertTrue(onScreen(new), "清單頁往左拖：還在清單")
        drag(1)
        shot("2b-after-drag")
        XCTAssertFalse(onScreen(start), "清單頁往右拖：不可以換到主畫面")
        if !(new.exists && new.isHittable) {
            print("SHOTS \(mode)：往右拖＝返回設定")
            row.tap()
            XCTAssertTrue(new.waitForExistence(timeout: 5))
            sleep(1)
        } else {
            print("SHOTS \(mode)：往右拖＝沒動，還在清單")
        }

        new.tap()
        sleep(2)
        shot("3-chat")
        let field = app.descendants(matching: .any)
            .matching(NSPredicate(format: "elementType IN {49, 52}")).firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        sleep(1)
        field.typeText("響鈴之後畫面卡住，要重開才會好\n第二行")
        sleep(1)
        shot("4-typing")
        // 輸入列整條要在鍵盤上面
        // 系統報的鍵盤框不含選字列（實測選字列高 45），要連選字列一起避開
        let keyboardTop = app.keyboards.firstMatch.frame.minY - 45
        print("SHOTS \(mode)：鍵盤上緣 \(keyboardTop)，輸入框底 \(field.frame.maxY)")
        XCTAssertGreaterThan(keyboardTop, 0)
        XCTAssertLessThanOrEqual(field.frame.maxY, keyboardTop + 1, "輸入框被鍵盤蓋住")
        XCTAssertLessThanOrEqual(button("傳送").frame.maxY, keyboardTop + 1, "傳送鈕被鍵盤蓋住")
        // 只看按鈕能不能按，不按：後面是正式資料庫
        XCTAssertTrue(button("傳送").isEnabled)
        XCTAssertTrue(button("附上截圖").exists)

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(new.waitForExistence(timeout: 5))
        sleep(1)
        shot("5-list-back")
        // 鍵盤收掉後再進對話頁：輸入列要回到最底下，不能停在半空中
        new.tap()
        sleep(2)
        shot("5b-chat-again")
        XCTAssertGreaterThan(field.frame.maxY, app.frame.height * 0.9, "鍵盤收掉後輸入列沒回到底")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(new.waitForExistence(timeout: 5))
        sleep(1)
        app.navigationBars.buttons.firstMatch.tap()
        waitUntil("返回設定") { !new.exists && onScreen(title) && row.isHittable }
        sleep(1)
        shot("6-settings-back")

        // 返回之後左右滑要恢復：設定 → 主畫面 → 設定，再上下捲一下
        // 雲端機器慢，偶爾會漏掉一次手勢：沒動就再拖一次並記下來，連兩次都沒動才算壞
        for trip in 1 ... 3 {
            swipe(1, "第 \(trip) 趟往右到主畫面") { onScreen(start) && !onScreen(title) }
            if trip == 1 { shot("7-swipe-home") }
            swipe(-1, "第 \(trip) 趟往左回設定") { onScreen(title) && !onScreen(start) }
            if trip == 1 { shot("8-swipe-settings") }
        }
        let before = row.frame.midY
        app.swipeDown(velocity: .slow)
        sleep(1)
        XCTAssertNotEqual(before, row.frame.midY, "設定頁上下捲得動")
    }
}
