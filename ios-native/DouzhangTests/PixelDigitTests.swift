@testable import Douzhang
import XCTest

/// 點陣數字：字形資料的格式、整串怎麼排、多寬、對到螢幕像素。
/// 字形是多米 12-24 選的字形二（6×9 格、冒號 2 格寬、字距 2 格）；格數寫死在「照設計稿」那一條，其他從資料讀。
final class PixelDigitTests: XCTestCase {
    private let glyphs = PixelDigitArt.glyphs

    /// 一個數字幾格寬、幾格高（拿 0 當代表，等寬等高另外有一條在查）
    private var wide: Int {
        glyphs["0"]?.first?.count ?? 0
    }

    private var tall: Int {
        glyphs["0"]?.count ?? 0
    }

    /// 冒號幾格寬（比數字窄）
    private var colon: Int {
        glyphs[":"]?.first?.count ?? 0
    }

    private func inked(_ rows: [String]) -> Int {
        rows.joined().filter { $0 == "#" }.count
    }

    func test該有的十四個字都在() {
        XCTAssertEqual(Set(glyphs.keys), Set("0123456789:+/%"))
    }

    func test每個字每一行一樣寬整套等高只有冒號比較窄() {
        XCTAssertGreaterThan(wide, 0)
        XCTAssertGreaterThan(tall, 0)
        for (key, rows) in glyphs {
            XCTAssertEqual(rows.count, tall, "\(key)")
            XCTAssertEqual(Set(rows.map(\.count)), [key == ":" ? colon : wide], "\(key)")
        }
        XCTAssertGreaterThan(colon, 0)
        XCTAssertLessThan(colon, wide)
    }

    func test照設計稿字形二的格數與大時間的大小() {
        XCTAssertEqual(wide, 6)
        XCTAssertEqual(tall, 9)
        XCTAssertEqual(colon, 2)
        XCTAssertEqual(Tokens.Pixel.digitGap, 2)
        // 「25:00」：四個數字 24 格、冒號 2 格、四個字距 8 格，一共 34 格；一格 6 點
        let clock = PixelDigitMath.size("25:00", cell: Tokens.Pixel.digitBig)
        XCTAssertEqual(clock, CGSize(width: 204, height: 54))
        // 「+25」一格 3 點：18 + 4 = 22 格；「3/17」一格 2 點：24 + 6 = 30 格
        XCTAssertEqual(PixelDigitMath.size("+25", cell: Tokens.Pixel.digitMid).width, 66)
        XCTAssertEqual(PixelDigitMath.size("3/17", cell: Tokens.Pixel.digitSmall).width, 60)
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
        XCTAssertEqual(size.width, CGFloat(4 * wide + colon + 4 * gap) * 6)
        XCTAssertEqual(size.height, CGFloat(tall) * 6)
        // 數字等寬：換成哪幾個數字都一樣寬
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
        // 有冒號（比較窄）的時候每一行還是一樣寬
        let mixed = PixelDigitMath.sprite("1:1")
        XCTAssertEqual(mixed.width, wide * 2 + colon + 2 * Tokens.Pixel.digitGap)
        XCTAssertEqual(Set(mixed.rows.map(\.count)), [mixed.width])
    }

    func test一格對到整數個螢幕像素最少一個() {
        XCTAssertEqual(PixelDigitMath.snapped(6, scale: 3), 6, accuracy: 0.0001)
        XCTAssertEqual(PixelDigitMath.snapped(2.4, scale: 2), 2.5, accuracy: 0.0001)
        XCTAssertEqual(PixelDigitMath.snapped(0.1, scale: 3), 1.0 / 3, accuracy: 0.0001)
        XCTAssertEqual(PixelDigitMath.snapped(6, scale: 0), 6)
    }
}
