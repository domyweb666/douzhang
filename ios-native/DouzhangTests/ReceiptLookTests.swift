@testable import Douzhang
import XCTest

/// 鈴響收據與設定的小算式：小番茄照分鐘變大小、音量軸旁邊寫什麼。
final class ReceiptLookTests: XCTestCase {
    func test小番茄二十五分鐘是原本大小越長越大() {
        let base = Tokens.Bell.dot(minutes: 25)
        XCTAssertEqual(base, Tokens.Shape.celebrateDot, accuracy: 0.001)
        XCTAssertGreaterThan(Tokens.Bell.dot(minutes: 50), base)
        XCTAssertLessThan(Tokens.Bell.dot(minutes: 15), base)
    }

    func test小番茄太短太長都夾住() {
        let smallest = Tokens.Shape.celebrateDot * CGFloat(Tokens.Bell.dotMin)
        let biggest = Tokens.Shape.celebrateDot * CGFloat(Tokens.Bell.dotMax)
        XCTAssertEqual(Tokens.Bell.dot(minutes: 1), smallest, accuracy: 0.001)
        XCTAssertEqual(Tokens.Bell.dot(minutes: 0), smallest, accuracy: 0.001)
        XCTAssertEqual(Tokens.Bell.dot(minutes: 240), biggest, accuracy: 0.001)
    }

    func test音量軸拉到最左寫關其他寫百分比() {
        XCTAssertEqual(Words.volumeValue(0), Words.restLongOff)
        XCTAssertEqual(Words.volumeValue(0.35), "35%")
        XCTAssertEqual(Words.volumeValue(1), "100%")
    }

    func test聲音開關跟著音量軸() {
        var settings = Store.blankSettings()
        XCTAssertTrue(settings.sound)
        settings.sound = false
        XCTAssertEqual(settings.soundVolume, 0)
        settings.sound = true
        XCTAssertEqual(settings.soundVolume, Params.soundVolumeDefault)
    }
}
