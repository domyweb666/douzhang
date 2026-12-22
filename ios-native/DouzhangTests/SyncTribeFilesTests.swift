@testable import Douzhang
import XCTest

/// 雲端多了一種檔：`<編號>/tribe.json`（部落的擺法）。路徑白名單、讀法、帳本怎麼看它。
/// 番茄與標籤那兩種檔的測試在 SyncFilesTests，答案不變。
final class SyncTribeFilesTests: XCTestCase {
    private let base = TribeSample.now
    private let device = SyncSample.other
    private let key = "2026-11-24"

    private var path: String {
        "\(device)/tribe.json"
    }

    private func sheet() -> TribeSheet {
        let small = TribePlot(typeId: "t3", tier: 0, paid: 50, startedAt: base, doneAt: base)
        return TribeSheet(plots: [4: small], marks: [4: base, 6: base + 1])
    }

    private func read(_ path: String, _ text: String) -> SyncFiles.Remote? {
        SyncFiles.piece(path, Data(text.utf8), except: SyncSample.phone)
    }

    // MARK: 路徑

    func test認得擺法檔別的寫法不認() {
        let place = SyncFiles.locate(path)
        XCTAssertEqual(place, SyncFiles.Place(device: device, month: nil, isTribe: true))
        XCTAssertNotEqual(place, SyncFiles.locate("\(device)/tags.json"))
        XCTAssertEqual(SyncFiles.locate("\(device)/tags.json")?.isTribe, false)
        XCTAssertEqual(SyncFiles.locate("\(device)/2026-11.json")?.isTribe, false)
        let bad = [
            "tribe.json",
            "\(device)/Tribe.json",
            "\(device)/tribe.txt",
            "\(device)/a/tribe.json",
            "\(device)/tribe.json/",
            "phone/tribe.json",
        ]
        for path in bad {
            XCTAssertNil(SyncFiles.locate(path), path)
        }
    }

    func test番茄那邊要寫的檔裡沒有擺法檔() {
        let state = SyncSample.state(key, SyncSample.bean("r1", at: base))
        let paths = SyncFiles.outgoing(state, device: device).keys.sorted()
        XCTAssertEqual(paths, ["\(device)/2026-11.json", "\(device)/tags.json"])
    }

    // MARK: 讀

    func test擺法檔讀出來只有擺法() throws {
        let text = try XCTUnwrap(TribeWire.text(sheet()))
        let piece = read(path, text)
        XCTAssertEqual(piece, SyncFiles.Remote(device: device, land: sheet()))
        XCTAssertEqual(piece?.isLandOnly, true)
    }

    func test自己的擺法檔不讀版本太新的壞的整檔跳過() throws {
        let text = try XCTUnwrap(TribeWire.text(sheet()))
        let own = "\(SyncSample.phone)/tribe.json"
        XCTAssertNil(read(own, text))
        XCTAssertNil(read(path, #"{"v":3,"plots":{},"marks":{}}"#))
        XCTAssertNil(read(path, "{壞"))
        let big = Data(count: Params.cloudTribeBytes + 1)
        XCTAssertNil(SyncFiles.piece(path, big, except: SyncSample.phone))
    }

    /// 最怕的一種錯：擺法檔被當成標籤檔讀，別台就多出一批標籤。
    func test擺法檔不會被當成標籤檔() throws {
        let tagsPath = "\(device)/tags.json"
        let tags = try XCTUnwrap(SyncFiles.outgoing(Store.blank(), device: device)[tagsPath])
        // 標籤檔的內容放在標籤檔的位置：讀得到標籤
        XCTAssertEqual(read(tagsPath, tags)?.types.isEmpty, false)
        // 同樣的內容放在擺法檔的位置：一個標籤都不會讀出來
        XCTAssertEqual(read(path, tags)?.types ?? [], [])
        XCTAssertEqual(read(path, tags)?.removed ?? [], [])
        // 反過來，擺法的內容放在標籤檔的位置：不會讀出擺法
        let land = try XCTUnwrap(TribeWire.text(sheet()))
        XCTAssertNil(read(tagsPath, land)?.land)
    }

    func test同一台的擺法與日子併在一起() throws {
        let state = SyncSample.state(key, SyncSample.bean("r1", at: base))
        var files = SyncFiles.outgoing(state, device: device)
        files[path] = try XCTUnwrap(TribeWire.text(sheet()))
        files["\(SyncSample.third)/tribe.json"] = files[path]
        let data = files.mapValues { Data($0.utf8) }
        let remotes = SyncFiles.remotes(data, except: SyncSample.phone)
        XCTAssertEqual(remotes.map(\.device), [device, SyncSample.third])
        XCTAssertEqual(remotes.first?.land, sheet())
        XCTAssertEqual(remotes.first?.days, state.days)
        XCTAssertEqual(remotes.first?.types, state.settings.types)
        XCTAssertEqual(remotes.first?.isLandOnly, false)
        // 另一台只讀到擺法檔
        XCTAssertEqual(remotes.last, SyncFiles.Remote(device: SyncSample.third, land: sheet()))
        XCTAssertEqual(remotes.last?.isLandOnly, true)
        XCTAssertFalse(SyncFiles.Remote(device: device).isLandOnly)
        // 一檔一份、先後倒過來併，結果一樣
        let pieces = data.compactMap { SyncFiles.piece($0.key, $0.value, except: SyncSample.phone) }
        XCTAssertEqual(SyncFiles.joined(pieces.reversed()), remotes)
    }

    /// 只有擺法的別台不進番茄的合併；真的進了也不會動到番茄以外的東西。
    func test番茄的合併不看擺法() {
        let state = SyncSample.state(key, SyncSample.bean("r1", at: base))
        let plain = SyncFiles.Remote(device: device)
        let landed = SyncFiles.Remote(device: device, land: sheet())
        XCTAssertEqual(SyncMerge.merged(state, [landed]), SyncMerge.merged(state, [plain]))
    }

    // MARK: 帳本

    func test帳本少了擺法檔不算雲端被清空() {
        let tags = CloudLedger.tagsPath(device)
        let month = "\(device)/2026-11.json"
        var book = CloudLedger(device: device)
        book.seen = true
        book.sent = [tags: "a", month: "b", path: "c"]
        let listed = { (paths: [String]) in paths.map { CloudFile(path: $0, isReady: true) } }
        XCTAssertFalse(book.isGone(listed([tags, month, path])))
        XCTAssertFalse(book.isGone(listed([tags, month])))
        // 擺法檔與一個月份檔都不見：照舊只算少一個月份檔，是意外，補寫就好
        XCTAssertFalse(book.isGone(listed([tags])))
        // 標籤檔不見、少兩個月份檔、整個空了：照舊算被清空
        XCTAssertTrue(book.isGone(listed([month, path])))
        XCTAssertTrue(book.isGone([]))
        book.sent["\(device)/2026-10.json"] = "d"
        XCTAssertTrue(book.isGone(listed([tags, path])))
        // 擺法檔不算番茄
        XCTAssertFalse(CloudLedger(device: device, sent: [tags: "a", path: "c"]).hasSentRecords)
    }
}
