@testable import Douzhang
import XCTest

/// 擺法檔讀不懂的手機碰上 iCloud 同步：真的接頭、真的檔，iCloud 用本機資料夾扮。
/// 小本子自己的行為在 TribeFileTests，這裡只看那個檔有沒有被寫到雲端。
@MainActor
final class TribeFileCloudTests: XCTestCase {
    private let now = TribeSample.now
    /// 房子要兩種都夠才蓋得成：石頭 120、顏料 50、木材 40
    private let rich = TribeSample.have(["t2": 120, "t3": 50, "t4": 40])
    private let house = TribeSample.offer("t2", tier: 1)
    private let charm = TribeSample.offer("t3", tier: 0)

    /// 這支手機自己的資料夾裡的一本，照 app 的接法：它每次存檔就讓接頭看一次。
    private func tribe(for phone: TestPhone, in folder: URL) -> TribeBook {
        let book = TribeBook(folder: folder, defaults: nil)
        let link = phone.link
        link.tribe = book
        book.onChange = { [weak link] in link?.saved() }
        return book
    }

    private func landFiles(_ phone: TestPhone) -> [String] {
        phone.drive.written.filter { $0.hasSuffix(TribeWire.fileName) }
    }

    /// 原檔讀不懂的手機：自己在雲端那份不准蓋掉，動了東西、重開 app 都一樣。
    func test原檔讀不懂的手機不蓋掉雲端那份() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a", bean: "r1")
        await one.turnOn()
        let path = "\(one.device)/tribe.json"
        let small = TribePlot(typeId: "t3", tier: 0, paid: 50, startedAt: now, doneAt: now)
        let lit = TreeLog(nodes: ["tech:0:t2": TreeBuy(parts: ["t2": 40], time: now)])
        let sheet = TribeSheet(plots: [7: small], marks: [7: now], tree: lit)
        let whole = try XCTUnwrap(TribeWire.text(sheet))
        try stage.put(whole, at: path)
        let folder = stage.root.appendingPathComponent("tribe-a")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(TribeBook.fileName)
        try Data("{壞".utf8).write(to: url)
        for _ in 0 ..< 2 {
            // 第二輪是重開 app：新檔讀得懂，旁邊還留著讀不懂的那份，還是不傳
            let book = tribe(for: one, in: folder)
            book.start(house, at: 3, state: rich, now: now)
            await one.wakeUp()
            await CloudStage.moment()
            await one.idle()
            XCTAssertEqual(stage.text(path), whole)
            XCTAssertEqual(landFiles(one), [])
            XCTAssertEqual(book.plots.keys.sorted(), [3])
        }
        let kept = folder.appendingPathComponent(TribeFile.copyName(1))
        XCTAssertEqual(try String(contentsOf: kept, encoding: .utf8), "{壞")
    }

    /// 對照：同一種接法，檔讀得懂（全新安裝沒有檔）的手機照常傳。
    func test全新安裝的手機照常傳() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a", bean: "r1")
        let book = tribe(for: one, in: stage.root.appendingPathComponent("tribe-a"))
        book.start(charm, at: 9, state: rich, now: now)
        XCTAssertTrue(book.isSaved)
        await one.turnOn()
        XCTAssertEqual(landFiles(one), ["\(one.device)/tribe.json"])
    }

    /// 另存的那份沒了（讀得懂合回來了、或清除過）：下一次打開就恢復傳。
    func test另存的沒了之後恢復傳() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a", bean: "r1")
        let folder = stage.root.appendingPathComponent("tribe-a")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("{壞".utf8).write(to: folder.appendingPathComponent(TribeBook.fileName))
        let first = tribe(for: one, in: folder)
        first.start(house, at: 3, state: rich, now: now)
        await one.turnOn()
        XCTAssertFalse(one.drive.written.isEmpty)
        XCTAssertEqual(landFiles(one), [])
        let kept = folder.appendingPathComponent(TribeFile.copyName(1))
        try FileManager.default.removeItem(at: kept)
        let again = tribe(for: one, in: folder)
        XCTAssertEqual(again.plots.keys.sorted(), [3])
        await one.wakeUp()
        await CloudStage.moment()
        await one.idle()
        XCTAssertEqual(landFiles(one), ["\(one.device)/tribe.json"])
    }
}
