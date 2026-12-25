@testable import Douzhang
import XCTest

/// 「這趟為誰專注」那張半頁的字（GG3）：一趟換什麼、下一樣、整列與鉛筆讀屏念的（WordsPixelSheet），
/// 與一列要寫哪幾句（TagPickLines）。份數與還差幾份是規則算好帶進來的，這裡只查句子怎麼組、哪幾句不寫。
final class TribeGodsWordsTests: XCTestCase {
    /// 大地之神那條線的下一樣是第二棟（水井），還差這麼多份。
    private func well(lack: Int) -> TribeGoal {
        TribeGoal(
            typeId: "t1",
            god: .earth,
            tier: 2,
            isSite: false,
            want: 300,
            lack: lack,
            left: lack
        )
    }

    // MARK: 一趟換什麼

    func test一趟幾分換哪一種物資幾份() {
        let grain = WordsPixelSheet.godsTrip(len: 45, goods: .grain, amount: 45)
        XCTAssertEqual(grain, "一趟 45 分，換穀子 45 份")
        let clay = WordsPixelSheet.godsTrip(len: 30, goods: .clay, amount: 36)
        XCTAssertEqual(clay, "一趟 30 分，換陶土 36 份")
    }

    func test這趟換零份時只寫一趟幾分不寫零() {
        let none = WordsPixelSheet.godsTrip(len: 45, goods: .grain, amount: 0)
        XCTAssertEqual(none, "一趟 45 分")
        XCTAssertFalse(none.contains("0 份"))
    }

    func test部落關掉只寫一趟幾分() {
        XCTAssertEqual(WordsPixelSheet.godsTrip(len: 25, goods: nil, amount: 25), "一趟 25 分")
    }

    // MARK: 下一樣

    func test下一樣還差幾份() {
        XCTAssertEqual(WordsPixelSheet.godsNext(name: "水井", lack: 200), "下一樣：水井，還差 200 份")
    }

    func test現在就蓋得起時不寫還差零份() {
        let ready = WordsPixelSheet.godsNext(name: "水井", lack: 0)
        XCTAssertEqual(ready, "下一樣：水井，蓋得起了")
        XCTAssertFalse(ready.contains("0"))
    }

    // MARK: 讀屏

    func test整列讀屏有的才念() {
        let full = WordsPixelSheet.godsSpoken(
            name: "工作",
            god: "大地之神",
            trip: "一趟 45 分，換穀子 45 份",
            next: "下一樣：水井，還差 200 份"
        )
        XCTAssertEqual(full, "工作，大地之神，一趟 45 分，換穀子 45 份，下一樣：水井，還差 200 份")
        let plain = WordsPixelSheet.godsSpoken(name: "工作", god: nil, trip: "一趟 45 分", next: nil)
        XCTAssertEqual(plain, "工作，一趟 45 分")
    }

    func test鉛筆讀屏帶那個標籤的名字() {
        XCTAssertEqual(WordsPixelSheet.godsEdit("工作"), "改工作的名字、顏色、長度")
        XCTAssertEqual(WordsPixelSheet.godsEdit("閱讀"), "改閱讀的名字、顏色、長度")
    }

    // MARK: 一列要寫哪幾句

    func test部落開著一列有神名換什麼與下一樣() {
        let tribe = TagPickTribe(god: .earth, amount: 45, goal: well(lack: 200))
        let lines = TagPickLines(name: "工作", len: 45, tribe: tribe)
        XCTAssertEqual(lines.god, "大地之神")
        XCTAssertEqual(lines.trip, "一趟 45 分，換穀子 45 份")
        XCTAssertEqual(lines.next, "下一樣：水井，還差 200 份")
        XCTAssertEqual(lines.spoken, "工作，大地之神，一趟 45 分，換穀子 45 份，下一樣：水井，還差 200 份")
    }

    func test五棟都蓋好那一行不寫() {
        let tribe = TagPickTribe(god: .nameless, amount: 30, goal: nil)
        let lines = TagPickLines(name: "休閒", len: 30, tribe: tribe)
        XCTAssertEqual(lines.god, "無名之神")
        XCTAssertEqual(lines.trip, "一趟 30 分，換陶土 30 份")
        XCTAssertNil(lines.next)
        XCTAssertEqual(lines.spoken, "休閒，無名之神，一趟 30 分，換陶土 30 份")
    }

    func test今天的物資領完了還是寫下一樣() {
        let tribe = TagPickTribe(god: .earth, amount: 0, goal: well(lack: 0))
        let lines = TagPickLines(name: "工作", len: 45, tribe: tribe)
        XCTAssertEqual(lines.trip, "一趟 45 分")
        XCTAssertEqual(lines.next, "下一樣：水井，蓋得起了")
        XCTAssertEqual(lines.spoken, "工作，大地之神，一趟 45 分，下一樣：水井，蓋得起了")
    }

    func test部落關掉一列只有名字與一趟幾分() {
        let lines = TagPickLines(name: "工作", len: 45, tribe: nil)
        XCTAssertNil(lines.god)
        XCTAssertNil(lines.next)
        XCTAssertEqual(lines.trip, "一趟 45 分")
        XCTAssertEqual(lines.spoken, "工作，一趟 45 分")
    }
}
