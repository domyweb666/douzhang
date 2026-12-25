@testable import Douzhang
import XCTest

/// 小工具那一包怎麼寫進資料夾、什麼時候叫系統重畫；部落小圖畫不畫得出來。
final class WidgetShelfTests: XCTestCase {
    private let base = Moment.local(2026, 12, 25, 9)

    /// 這個測試自己的資料夾，測完刪掉
    private func makeFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("widget-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: folder)
        }
        return folder
    }

    private func look(_ state: AppState = Store.blank()) -> WidgetSceneLook {
        WidgetSceneLook(Tribe.snapshot(state, plots: [:], now: base))
    }

    // MARK: 那一包

    @MainActor
    func test寫進去再讀出來一模一樣() throws {
        let folder = try makeFolder()
        let pack = WidgetPlan.pack(Machine.start(Store.blank(), now: base), now: base)
        try WidgetStore.save(pack, in: folder)
        XCTAssertEqual(WidgetStore.load(from: folder), pack)
    }

    /// 更新後還沒開過 app：資料夾裡是舊版寫的那一包，卡片多帶一個旗桿色
    @MainActor
    func test舊的那一包多帶一個旗桿色照樣讀得進來() throws {
        let folder = try makeFolder()
        let pack = WidgetPlan.pack(Machine.start(Store.blank(), now: base), now: base)
        let data = try JSONEncoder().encode(pack)
        var old = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var card = try XCTUnwrap(old["card"] as? [String: Any])
        card["leaf"] = 0xB5824F
        old["card"] = card
        let file = folder.appendingPathComponent("widget-pack.json")
        try JSONSerialization.data(withJSONObject: old).write(to: file)
        XCTAssertEqual(WidgetStore.load(from: folder), pack)
    }

    @MainActor
    func test沒有資料夾沒有檔讀不懂都回空的() throws {
        let folder = try makeFolder()
        XCTAssertNil(WidgetStore.load(from: nil))
        XCTAssertNil(WidgetStore.load(from: folder))
        let file = folder.appendingPathComponent("widget-pack.json")
        try Data("{".utf8).write(to: file)
        XCTAssertNil(WidgetStore.load(from: folder))
    }

    @MainActor
    func test內容沒變不重寫也不吵系統狀態變了才寫() throws {
        let folder = try makeFolder()
        var reloads = 0
        let shelf = WidgetShelf(folder: folder) { reloads += 1 }
        let idle = Store.blank()
        shelf.sync(idle, now: base)
        shelf.sync(idle, now: base + Moment.minute)
        XCTAssertEqual(reloads, 1)
        let focusing = Machine.start(idle, now: base + Moment.minute)
        shelf.sync(focusing, now: base + Moment.minute)
        XCTAssertEqual(reloads, 2)
        XCTAssertEqual(WidgetStore.load(from: folder)?.card.stage, .focus)
        // 開機、回到前景：內容一樣也再寫一次
        shelf.sync(focusing, now: base + Moment.minute, force: true)
        XCTAssertEqual(reloads, 3)
    }

    @MainActor
    func test沒有群組資料夾就什麼都不做() {
        var reloads = 0
        let shelf = WidgetShelf(folder: nil) { reloads += 1 }
        shelf.sync(Store.blank(), now: base)
        shelf.paint(look())
        XCTAssertEqual(reloads, 0)
    }

    // MARK: 部落小圖

    @MainActor
    func test部落小圖畫得出來大小是格數而且不是一片空白() throws {
        let image = try XCTUnwrap(WidgetScenePaint.image(look(), scene: .idle, dark: false))
        let pixels = try XCTUnwrap(image.cgImage)
        XCTAssertEqual(pixels.width, Tokens.WidgetArt.cols)
        XCTAssertEqual(pixels.height, Tokens.WidgetArt.rows)
        let data = try XCTUnwrap(pixels.dataProvider?.data as Data?)
        // 天與地至少兩種顏色：整張同一個位元組就是沒畫出來
        XCTAssertGreaterThan(Set(data).count, 2)
    }

    @MainActor
    func test平常與專注中淺色與深色各是不一樣的圖() throws {
        let plain = try XCTUnwrap(WidgetScenePaint.png(look(), scene: .idle, dark: false))
        let bright = try XCTUnwrap(WidgetScenePaint.png(look(), scene: .focus, dark: false))
        let night = try XCTUnwrap(WidgetScenePaint.png(look(), scene: .idle, dark: true))
        XCTAssertNotEqual(plain, bright)
        XCTAssertNotEqual(plain, night)
    }

    /// 窗比圖扁，圖貼著下緣放大，最上面會被切掉：每款手機的中小工具都不准切到太陽與雲
    func test太陽與雲在每款手機的窗裡都不會被切到() {
        typealias Art = Tokens.WidgetArt
        let sizes: [(wide: CGFloat, tall: CGFloat)] = [
            (321, 148), (329, 155), (338, 158), (360, 169), (364, 170), (372, 176),
        ]
        for size in sizes {
            let window = size.tall - WidgetTokens.stripLine - WidgetTokens.stripTall
            let cell = max(size.wide / CGFloat(Art.cols), window / CGFloat(Art.rows))
            let cut = CGFloat(Art.rows) - window / cell
            for top in [Art.sunTop, Art.sunTopFocus, Art.cloudTop] {
                XCTAssertGreaterThan(CGFloat(top), cut, "\(size.wide)×\(size.tall)")
            }
        }
    }

    @MainActor
    func test部落變了才重畫關掉就把圖刪掉() throws {
        let folder = try makeFolder()
        var reloads = 0
        let shelf = WidgetShelf(folder: folder) { reloads += 1 }
        let file = WidgetStore.sceneURL(.idle, dark: false, in: folder)
        shelf.paint(look())
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
        XCTAssertEqual(reloads, 1)
        shelf.paint(look())
        XCTAssertEqual(reloads, 1)
        shelf.paint(nil)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        XCTAssertEqual(reloads, 2)
    }
}
