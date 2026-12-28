@testable import Douzhang
import XCTest

/// 小本子帶出門的那一半：每塊地動過的時刻、別台的擺法合進來、匯入檔帶的擺法換上去。
/// 存檔、升級、三個動作本身在 TribeBookTests，答案不變。
@MainActor
final class TribeBookShareTests: XCTestCase {
    private let suite = "TribeBookShareTests-" + UUID().uuidString
    private let now = TribeSample.now
    /// 工作 60 份（夠動工第一棟）、閱讀 50 份（夠一個小東西）
    private let state = TribeSample.have(["t2": 60, "t3": 50])
    private let house = TribeSample.offer("t2", tier: 1)

    private var folder: URL {
        URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(suite)
    }

    private var fileURL: URL {
        folder.appendingPathComponent(TribeBook.fileName)
    }

    private var small: TribePlot {
        TribePlot(typeId: "t3", tier: 0, paid: 50, startedAt: now, doneAt: now)
    }

    /// 樹上點過一顆（工作那條線第一排的技術）
    private var lit: TreeLog {
        TreeLog(nodes: ["tech:0:t2": TreeBuy(parts: ["t2": 40], time: now)])
    }

    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: folder.path) {
            try FileManager.default.removeItem(at: folder)
        }
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }

    private func book() -> TribeBook {
        TribeBook(folder: folder, defaults: UserDefaults(suiteName: suite))
    }

    // MARK: 動過的時刻

    func test三個動作各記一次時刻失敗不記() {
        let first = book()
        first.start(house, at: 3, state: state, now: now)
        XCTAssertEqual(first.marks, [3: now])
        // 同一毫秒再動一次：時刻還是往前走
        let more = TribeSample.have(["t2": 320])
        first.give(at: 3, state: more, now: now)
        XCTAssertEqual(first.marks, [3: now + 1])
        // 手機時鐘往回調過
        first.clear(at: 3, state: more, now: now - Moment.minute)
        XCTAssertTrue(first.plots.isEmpty)
        XCTAssertEqual(first.marks, [3: now + 2])
        XCTAssertEqual(first.give(at: 5, state: more, now: now), .failure(.nothingHere))
        XCTAssertEqual(first.clear(at: 40, state: more, now: now), .failure(.outOfRange))
        XCTAssertEqual(first.marks, [3: now + 2])
        // 存進檔、讀得回來：拆掉的那一塊時刻還在
        XCTAssertEqual(book().sheet, first.sheet)
        XCTAssertFalse(first.sheet.isEmpty)
    }

    func test舊檔沒有時刻讀進來自動補而且不寫檔() throws {
        let text = """
        {"v":2,"plots":{"3":{"typeId":"t2","tier":1,"paid":60,"startedAt":1000},
        "4":{"typeId":"t3","tier":0,"paid":50,"startedAt":1000,"doneAt":2000}},
        "marks":{"4":5000,"9":7000,"40":1}}
        """
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: fileURL)
        let loaded = book()
        // 沒有時刻的補動工那一刻；本來有的照舊；拆掉的留著；範圍外的丟掉
        XCTAssertEqual(loaded.marks, [3: 1000, 4: 5000, 9: 7000])
        XCTAssertEqual(loaded.plots.keys.sorted(), [3, 4])
        XCTAssertEqual(try Data(contentsOf: fileURL), Data(text.utf8))
        XCTAssertTrue(loaded.isSaved)
    }

    // MARK: 別台的合進來

    func test別台的擺法有變才換才存() {
        let first = book()
        var saves = 0
        first.onChange = { saves += 1 }
        first.take([])
        first.take([TribeSheet()])
        XCTAssertEqual(saves, 0)
        first.start(house, at: 3, state: state, now: now)
        XCTAssertEqual(saves, 1)
        first.take([first.sheet])
        XCTAssertEqual(saves, 1)
        let theirs = TribeSheet(plots: [7: small], marks: [7: now])
        first.take([theirs])
        XCTAssertEqual(saves, 2)
        XCTAssertEqual(first.plots.keys.sorted(), [3, 7])
        XCTAssertEqual(book().sheet, first.sheet)
        first.take([theirs])
        XCTAssertEqual(saves, 2)
        // 別台後來把第 3 塊拆了
        first.take([TribeSheet(marks: [3: now + 60])])
        XCTAssertEqual(saves, 3)
        XCTAssertEqual(first.plots, [7: small])
        XCTAssertEqual(first.marks, [3: now + 60, 7: now])
    }

    func test本機時刻帶小數不算有變() {
        let first = book()
        first.start(house, at: 3, state: state, now: now + 0.25)
        var saves = 0
        first.onChange = { saves += 1 }
        first.take([TribeSheet(plots: first.plots, marks: first.marks)])
        first.take([TribeSheet(marks: [3: now - 5])])
        XCTAssertEqual(saves, 0)
        XCTAssertEqual(first.plots[3]?.startedAt, now + 0.25)
    }

    /// 這支手機的時鐘比較慢：搬過去的那一塊也要比搬走前的晚，別台留著的舊檔才壓不掉它。
    func test時鐘慢的手機搬家搬過去的時刻比原地的晚() throws {
        let first = book()
        first.start(house, at: 3, state: state, now: now)
        let stale = first.sheet
        _ = try first.move(from: 3, to: 9, state: state, now: now - Moment.minute).get()
        XCTAssertEqual(first.marks, [3: now + 1, 9: now + 1])
        let other = TribeJoin.merged(stale, [TribeSheet(plots: first.plots, marks: [9: now + 1])])
        XCTAssertEqual(TribeJoin.merged(first.sheet, [other]).plots.keys.sorted(), [9])
    }

    /// 拆掉、搬走、換掉都比原本的晚至少 1 毫秒（時鐘慢也一樣）：拿到舊檔不會復活。
    func test拆掉搬走換掉的碰到舊檔不會復活() throws {
        for time in [now, now - Moment.minute] {
            let first = book()
            first.adopt(TribeSheet(plots: [7: small], marks: [7: now]))
            let stale = first.sheet
            _ = try first.move(from: 7, to: 9, state: state, now: time).get()
            first.take([stale])
            XCTAssertEqual(first.plots.keys.sorted(), [9])
            let moved = first.sheet
            _ = try first.clear(at: 9, state: state, now: time).get()
            first.take([stale, moved])
            XCTAssertTrue(first.plots.isEmpty)
            XCTAssertTrue(TribeJoin.merged(stale, [moved, first.sheet]).plots.isEmpty)
            first.adopt(TribeSheet(plots: [7: small], marks: [7: now + 9]))
            let before = first.sheet
            first.hold(TribeSheet(plots: [2: small]))
            first.adoptHeld(now: time)
            first.take([before, stale, moved])
            XCTAssertEqual(first.plots.keys.sorted(), [2])
            first.reset()
        }
    }

    // MARK: 匯入檔帶的

    func test拿著的按了換掉才換每一塊都記現在的時刻() {
        let first = book()
        first.start(house, at: 3, state: state, now: now)
        first.take([TribeSheet(marks: [9: now + 5])])
        first.hold(TribeSheet(plots: [7: small]))
        XCTAssertEqual(first.plots.keys.sorted(), [3])
        let later = now + Moment.minute
        first.adoptHeld(now: later)
        XCTAssertEqual(first.plots, [7: small])
        XCTAssertEqual(first.marks, [3: later, 7: later, 9: later])
        XCTAssertNil(first.held)
        XCTAssertEqual(book().sheet, first.sheet)
        // 換過一次就沒有拿著的了：再叫不動
        first.adoptHeld(now: later + 5)
        XCTAssertEqual(first.marks, [3: later, 7: later, 9: later])
    }

    func test沒有拿著東西或丟掉之後不換() {
        let first = book()
        first.start(house, at: 3, state: state, now: now)
        let before = first.sheet
        first.hold(nil)
        first.adoptHeld(now: now + 9)
        XCTAssertEqual(first.sheet, before)
        first.hold(TribeSheet(plots: [7: small]))
        first.dropHeld()
        first.adoptHeld(now: now + 9)
        XCTAssertEqual(first.sheet, before)
    }

    func test匯入的樹是合進來不是換掉檔裡只有樹時地塊留著() {
        let first = book()
        first.start(house, at: 3, state: state, now: now)
        first.keep(tree: lit)
        // 舊備份沒點過這一顆、點過另一顆：換掉地塊，兩顆都在
        let other = TreeLog(nodes: ["rite:0:t2": TreeBuy(parts: ["t2": 30], time: now + 7)])
        first.hold(TribeSheet(plots: [7: small], tree: other))
        first.adoptHeld(now: now + Moment.minute)
        XCTAssertEqual(first.plots, [7: small])
        XCTAssertEqual(first.tree.nodes.keys.sorted(), ["rite:0:t2", "tech:0:t2"])
        XCTAssertEqual(book().sheet, first.sheet)
        // 檔裡只有樹的狀態：現有的地塊與時刻都不動
        let before = first.sheet
        first.hold(TribeSheet(tree: lit))
        first.adoptHeld(now: now + 2 * Moment.minute)
        XCTAssertEqual(first.sheet, before)
    }

    // MARK: 清除、存不進去、存檔的通知

    func test清除連時刻與拿著的一起清() {
        let first = book()
        first.start(house, at: 3, state: state, now: now)
        first.clear(at: 3, state: state, now: now)
        first.hold(TribeSheet(plots: [7: small]))
        first.keep(tree: lit)
        XCTAssertFalse(first.sheet.isEmpty)
        first.reset()
        XCTAssertTrue(first.sheet.isEmpty)
        XCTAssertTrue(first.tree.isEmpty)
        XCTAssertNil(first.held)
        XCTAssertTrue(book().sheet.isEmpty)
    }

    func test存不進去時不交出要傳的那一份() throws {
        // 資料夾的位置被一個檔佔住：開不了資料夾，寫什麼都不成
        try Data("x".utf8).write(to: folder)
        let stuck = book()
        XCTAssertEqual(stuck.cloudSheet, TribeSheet())
        stuck.start(house, at: 0, state: state, now: now)
        XCTAssertEqual(stuck.plots[0]?.paid, 60)
        XCTAssertFalse(stuck.isSaved)
        XCTAssertNil(stuck.cloudSheet)
        // 好了之後下一次存檔就交得出來
        try FileManager.default.removeItem(at: folder)
        stuck.markCardSeen(.chatter)
        XCTAssertTrue(stuck.isSaved)
        XCTAssertEqual(stuck.cloudSheet, stuck.sheet)
    }

    func test每次存檔通知一次只放記憶體的也通知() {
        let loose = TribeBook(folder: nil, defaults: nil)
        var saves = 0
        loose.onChange = { saves += 1 }
        loose.start(house, at: 3, state: state, now: now)
        XCTAssertEqual(saves, 1)
        loose.give(at: 9, state: state, now: now)
        XCTAssertEqual(saves, 1)
        loose.markCardSeen(.chatter)
        loose.markCardSeen(.chatter)
        XCTAssertEqual(saves, 2)
        loose.adopt(TribeSheet(plots: [7: small], marks: [7: now]))
        XCTAssertEqual(saves, 3)
        loose.reset()
        XCTAssertEqual(saves, 4)
        XCTAssertNotNil(loose.cloudSheet)
    }
}
