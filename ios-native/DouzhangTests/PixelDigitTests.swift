@testable import Douzhang
import XCTest

/// 點陣數字：字形資料的格式（哪一套字形都要過）、整串怎麼排、多寬、對到螢幕像素。
/// 字形還沒選定，這裡不寫死幾乘幾，從資料讀。
final class PixelDigitTests: XCTestCase {
    private let glyphs = PixelDigitArt.glyphs

    /// 一個字幾格寬、幾格高（拿 0 當代表，等寬等高另外有一條在查）
    private var wide: Int {
        glyphs["0"]?.first?.count ?? 0
    }

    private var tall: Int {
        glyphs["0"]?.count ?? 0
    }

    private func inked(_ rows: [String]) -> Int {
        rows.joined().filter { $0 == "#" }.count
    }

    func test該有的十四個字都在() {
        XCTAssertEqual(Set(glyphs.keys), Set("0123456789:+/%"))
    }

    func test每個字每一行一樣寬整套等寬等高() {
        XCTAssertGreaterThan(wide, 0)
        XCTAssertGreaterThan(tall, 0)
        for (key, rows) in glyphs {
            XCTAssertEqual(rows.count, tall, "\(key)")
            XCTAssertEqual(Set(rows.map(\.count)), [wide], "\(key)")
        }
    }

    func test字形只用有跟空兩種字而且每個字都有畫東西() {
        let marks: Set<Character> = ["#", "."]
        for (key, rows) in glyphs {
            XCTAssertEqual(Set(rows.joined()).subtracting(marks), [], "\(key)")
            XCTAssertGreaterThan(inked(rows), 0, "\(key)")
        }
    }

    func test每個字長得都不一樣() {
        XCTAssertEqual(Set(glyphs.values).count, glyphs.count)
    }

    func test總寬照字數與間隔算() {
        let gap = Tokens.Pixel.digitGap
        let size = PixelDigitMath.size("25:00", cell: 6)
        XCTAssertEqual(size.width, CGFloat(5 * wide + 4 * gap) * 6)
        XCTAssertEqual(size.height, CGFloat(tall) * 6)
        // 等寬：幾個字就是幾倍，哪幾個字都一樣
        XCTAssertEqual(PixelDigitMath.size("11:11", cell: 6), size)
        XCTAssertEqual(PixelDigitMath.size("7", cell: 2).width, CGFloat(wide) * 2)
        XCTAssertEqual(PixelDigitMath.size("", cell: 6), .zero)
    }

    func test不認得的字跳過不畫也不佔位子() {
        XCTAssertEqual(PixelDigitMath.size("2 5", cell: 6), PixelDigitMath.size("25", cell: 6))
        XCTAssertEqual(PixelDigitMath.sprite("2x5"), PixelDigitMath.sprite("25"))
        XCTAssertEqual(PixelDigitMath.size("份", cell: 6), .zero)
        XCTAssertTrue(PixelDigitMath.sprite("abc").runs.isEmpty)
    }

    func test拼出來的圖每一行一樣寬格子一格不少() {
        let art = PixelDigitMath.sprite("10")
        XCTAssertEqual(art.height, tall)
        XCTAssertEqual(art.width, wide * 2 + Tokens.Pixel.digitGap)
        XCTAssertEqual(Set(art.rows.map(\.count)), [art.width])
        let drawn = art.runs.reduce(0) { $0 + $1.length }
        XCTAssertEqual(drawn, inked(glyphs["1"] ?? []) + inked(glyphs["0"] ?? []))
        // 間隔可以換；給負的當成 0
        XCTAssertEqual(PixelDigitMath.sprite("10", gap: 3).width, wide * 2 + 3)
        XCTAssertEqual(PixelDigitMath.sprite("10", gap: -2).width, wide * 2)
    }

    func test一格對到整數個螢幕像素最少一個() {
        XCTAssertEqual(PixelDigitMath.snapped(6, scale: 3), 6, accuracy: 0.0001)
        XCTAssertEqual(PixelDigitMath.snapped(2.4, scale: 2), 2.5, accuracy: 0.0001)
        XCTAssertEqual(PixelDigitMath.snapped(0.1, scale: 3), 1.0 / 3, accuracy: 0.0001)
        XCTAssertEqual(PixelDigitMath.snapped(6, scale: 0), 6)
    }
}
