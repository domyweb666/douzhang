@testable import Douzhang
import XCTest

/// 鈴響時「今天」那條與設定的小算式：色塊照分鐘變大小、音量軸旁邊寫什麼。
final class ReceiptLookTests: XCTestCase {
    func test色塊二十五分鐘是二十點越長越大() {
        let base = Tokens.Bell.dot(minutes: 25)
        XCTAssertEqual(base, Tokens.Bell.dotBase, accuracy: 0.001)
        XCTAssertGreaterThan(Tokens.Bell.dot(minutes: 50), base)
        XCTAssertLessThan(Tokens.Bell.dot(minutes: 15), base)
    }

    func test色塊太短太長都夾住() {
        let smallest = Tokens.Bell.dotBase * CGFloat(Tokens.Bell.dotMin)
        let biggest = Tokens.Bell.dotMost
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
