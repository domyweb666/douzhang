@testable import Douzhang
import XCTest

/// 12-13 改版 C：番茄工作法三列的字、最下面那行跟著設定走；底部小圓點的第幾頁與換頁到頭就停。
final class RhythmDotsTests: XCTestCase {
    private func settings(_ mode: RestMode, every: Int = 4, minutes: Int = 15) -> AppSettings {
        var settings = Store.blank().settings
        settings.restMode = mode
        settings.restLongEvery = every
        settings.restLongMinutes = minutes
        return settings
    }

    func test三種休息的名字照舊() {
        XCTAssertEqual(Words.restModeTitle(.auto), "照我設的")
        XCTAssertEqual(Words.restModeTitle(.smart), "智能計時")
        XCTAssertEqual(Words.restModeTitle(.own), "不計時")
    }

    func test照我設的最下面那行跟著長休息的設定() {
        XCTAssertEqual(
            Words.restFooter(settings(.auto)),
            "到點會響。第 4 顆做完那次休 15 分，再從頭數。"
        )
        XCTAssertEqual(
            Words.restFooter(settings(.auto, every: 3, minutes: 30)),
            "到點會響。第 3 顆做完那次休 30 分，再從頭數。"
        )
    }

    func test長休息關著不寫第幾顆() {
        XCTAssertEqual(
            Words.restFooter(settings(.auto, every: 0)),
            "到點會響。長休息關著，每顆做完都休短休息。"
        )
    }

    func test智能計時那行的數字跟算法同一組() {
        XCTAssertEqual(
            Words.restFooter(settings(.smart)),
            "做的分鐘除以 5 就是休息，最少 3 分、最多 30 分。今天每做滿 100 分，那次多休 10 分。"
        )
        // 寫在字裡的數字就是算休息用的那幾個：25 分休 5，跨過 100 分那次多 10
        XCTAssertEqual(Store.smartRest(focused: 25, before: 0).minutes, 5)
        XCTAssertEqual(Store.smartRest(focused: 25, before: 75).minutes, 15)
        XCTAssertEqual(Store.smartRest(focused: 5, before: 0).minutes, 3)
        XCTAssertEqual(Store.smartRest(focused: 180, before: 0).minutes, 30)
    }

    func test不計時沒有休息長度() {
        XCTAssertEqual(
            Words.restFooter(settings(.own)),
            "休息不倒數，也不會響，所以沒有休息長度要設。"
        )
    }

    func test小圓點念第幾頁共幾頁() {
        XCTAssertEqual(Page.rack.number, 1)
        XCTAssertEqual(Page.home.number, 2)
        XCTAssertEqual(Page.settings.number, 3)
        XCTAssertEqual(Words.pageDots(Page.home.number, of: Page.allCases.count), "第 2 頁，共 3 頁")
    }

    func test換隔壁頁到頭就停還沒停好當主畫面() {
        XCTAssertEqual(Page.neighbor(of: .home, step: 1), .settings)
        XCTAssertEqual(Page.neighbor(of: .home, step: -1), .rack)
        XCTAssertEqual(Page.neighbor(of: .rack, step: -1), .rack)
        XCTAssertEqual(Page.neighbor(of: .settings, step: 1), .settings)
        XCTAssertEqual(Page.neighbor(of: nil, step: 1), .settings)
        XCTAssertEqual(Page.neighbor(of: nil, step: .zero), .home)
    }
}
