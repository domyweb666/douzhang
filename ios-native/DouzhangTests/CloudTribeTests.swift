@testable import Douzhang
import XCTest

/// 部落的擺法跟著 iCloud 同步走：真的接頭，iCloud 用本機資料夾扮。
/// 番茄那條線的時機在 CloudLinkTests 等，這裡只測多出來的那個檔，與它不會拖累番茄。
@MainActor
final class CloudTribeTests: XCTestCase {
    private let now = TribeSample.now
    /// 小本子驗動作用的番茄：石頭 120、顏料 50、木材 40。跟手機裡同步的那份狀態無關
    private let rich = TribeSample.have(["t2": 120, "t3": 50, "t4": 40])
    private let house = TribeSample.offer("t2", tier: 1)
    private let charm = TribeSample.offer("t3", tier: 0)

    /// 給這支手機接一本只放記憶體的小本子，照 app 的接法：它每次存檔就讓接頭看一次。
    private func tribe(for phone: TestPhone) -> TribeBook {
        let book = TribeBook(folder: nil, defaults: nil)
        let link = phone.link
        link.tribe = book
        book.onChange = { [weak link] in link?.saved() }
        return book
    }

    private func landFiles(_ phone: TestPhone) -> [String] {
        phone.drive.written.filter { $0.hasSuffix(TribeWire.fileName) }
    }

    func test兩台各蓋不同塊同步後一樣只寫自己的資料夾() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a")
        let two = try stage.phone("b")
        let first = tribe(for: one)
        let second = tribe(for: two)
        first.start(house, at: 3, state: rich, now: now)
        second.start(charm, at: 9, state: rich, now: now + 1)
        await one.turnOn()
        await two.turnOn()
        await one.wakeUp()
        XCTAssertEqual(first.plots.keys.sorted(), [3, 9])
        XCTAssertEqual(first.sheet, second.sheet)
        XCTAssertNotNil(stage.text("\(one.device)/tribe.json"))
        XCTAssertTrue(one.drive.written.allSatisfy { $0.hasPrefix("\(one.device)/") })
        XCTAssertTrue(two.drive.written.allSatisfy { $0.hasPrefix("\(two.device)/") })
    }

    func test一台拆掉另一台也沒了再同步不回來() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a")
        let two = try stage.phone("b")
        let first = tribe(for: one)
        let second = tribe(for: two)
        first.start(charm, at: 3, state: rich, now: now)
        await one.turnOn()
        await two.turnOn()
        XCTAssertEqual(second.plots.keys.sorted(), [3])
        first.clear(at: 3, state: rich, now: now + Moment.minute)
        await one.wakeUp()
        await two.wakeUp()
        XCTAssertTrue(second.plots.isEmpty)
        // 第二台手上還記著那一塊拆掉了：再來回幾趟都不會回來
        await one.wakeUp()
        await two.wakeUp()
        XCTAssertTrue(first.plots.isEmpty)
        XCTAssertTrue(second.plots.isEmpty)
        XCTAssertEqual(first.sheet, second.sheet)
    }

    func test沒動過部落的手機不寫擺法檔() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a", bean: "r1")
        let book = tribe(for: one)
        await one.turnOn()
        await one.wakeUp()
        XCTAssertTrue(book.sheet.isEmpty)
        XCTAssertFalse(one.drive.written.isEmpty)
        XCTAssertEqual(landFiles(one), [])
    }

    func test沒蓋東西但點過節點的也傳另一台合得到() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a")
        let two = try stage.phone("b")
        let first = tribe(for: one)
        let second = tribe(for: two)
        first.keep(tree: TreeLog(nodes: ["tech:0:t2": TreeBuy(parts: ["t2": 40], time: now)]))
        XCTAssertTrue(first.plots.isEmpty)
        await one.turnOn()
        await two.turnOn()
        await one.wakeUp()
        XCTAssertFalse(landFiles(one).isEmpty)
        XCTAssertEqual(second.tree, first.tree)
        XCTAssertEqual(second.tree.nodes.keys.sorted(), ["tech:0:t2"])
    }

    func test擺法沒變不重寫變了只多寫擺法檔() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a", bean: "r1")
        let book = tribe(for: one)
        book.start(house, at: 3, state: rich, now: now)
        await one.turnOn()
        let written = one.drive.written
        XCTAssertEqual(landFiles(one).count, 1)
        // 存檔了但擺法沒變；再拉一趟也一樣
        book.markCardSeen(.chatter)
        await one.wakeUp()
        await CloudStage.moment()
        await one.idle()
        XCTAssertEqual(one.drive.written, written)
        // 擺法變了：番茄與標籤的檔內容沒變，不重寫
        book.start(charm, at: 9, state: rich, now: now)
        await CloudStage.until("傳上去") { one.drive.written.count > written.count }
        await CloudStage.moment()
        await one.idle()
        let extra = Array(one.drive.written.dropFirst(written.count))
        XCTAssertEqual(extra, ["\(one.device)/tribe.json"])
    }

    func test別台的擺法檔壞了或太新番茄照樣合() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a", bean: "r1")
        let two = try stage.phone("b", bean: "r2")
        await one.turnOn()
        let path = "\(one.device)/tribe.json"
        try stage.put("{壞", at: path)
        let second = tribe(for: two)
        second.start(house, at: 3, state: rich, now: now)
        await two.turnOn()
        XCTAssertEqual(two.host.ids, ["r1", "r2"])
        let small = #"{"typeId":"t3","tier":0,"paid":50,"startedAt":1000,"doneAt":1000}"#
        try stage.put(#"{"v":5,"plots":{"5":\#(small)},"marks":{"3":9e11}}"#, at: path)
        two.host.keep("r3")
        await two.wakeUp()
        XCTAssertEqual(two.host.ids, ["r1", "r2", "r3"])
        XCTAssertEqual(second.plots.keys.sorted(), [3])
        // 換成讀得懂的：這才合進來
        try stage.put(#"{"v":1,"plots":{"5":\#(small)},"marks":{"5":1000}}"#, at: path)
        await two.wakeUp()
        XCTAssertEqual(second.plots.keys.sorted(), [3, 5])
    }

    func test第一次拉完之前不傳擺法() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a")
        let book = tribe(for: one)
        one.drive.isBroken = true
        await one.turnOn()
        book.start(house, at: 3, state: rich, now: now)
        await CloudStage.moment()
        await one.idle()
        XCTAssertTrue(one.drive.written.isEmpty)
        one.drive.isBroken = false
        await one.wakeUp()
        XCTAssertEqual(landFiles(one), ["\(one.device)/tribe.json"])
    }

    func test沒接小本子的手機照舊只有番茄() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let one = try stage.phone("a", bean: "r1")
        let two = try stage.phone("b", bean: "r2")
        let first = tribe(for: one)
        first.start(house, at: 3, state: rich, now: now)
        await one.turnOn()
        await two.turnOn()
        await one.wakeUp()
        XCTAssertEqual(two.host.ids, ["r1", "r2"])
        XCTAssertEqual(one.host.ids, ["r1", "r2"])
        XCTAssertEqual(landFiles(two), [])
        XCTAssertEqual(two.drive.written.count, 2)
        XCTAssertEqual(first.plots.keys.sorted(), [3])
    }

    /// 別台只讀到擺法檔（番茄與標籤的檔還沒下載好）：擺法照合，番茄那邊當作沒有那一台，
    /// 本機的紀錄一筆都不重排。
    func test只有擺法檔的別台不讓番茄多合一次() async throws {
        let stage = CloudStage()
        defer { stage.clean() }
        let small = #"{"typeId":"t3","tier":0,"paid":50,"startedAt":1000,"doneAt":1000}"#
        let text = #"{"v":1,"plots":{"4":\#(small)},"marks":{"4":1000}}"#
        try stage.put(text, at: "\(SyncSample.other)/tribe.json")
        let one = try stage.phone("a")
        let late = SyncSample.bean("r2", at: CloudStage.base + Moment.minute)
        let early = SyncSample.bean("r1", at: CloudStage.base)
        one.host.state = SyncSample.state([CloudStage.day: DayRecord(beans: [late, early])])
        let book = tribe(for: one)
        await one.turnOn()
        XCTAssertEqual(book.plots.keys.sorted(), [4])
        XCTAssertEqual(SyncSample.beans(one.host.state).map(\.id), ["r2", "r1"])
    }
}
