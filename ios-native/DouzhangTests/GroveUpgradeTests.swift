@testable import Douzhang
import XCTest

/// 第 3 版（與更早）升到第 4 版：東西一塊都沒少、來回幾次都一樣（LL 規格 2.4 第 1、2 條）。
/// 存檔是造的（GroveSaves），不是真機匯出的。物資的數字屬於規則那一包，這裡只查現在的算法前後一樣。
@MainActor
final class GroveUpgradeTests: XCTestCase {
    private let suite = "GroveUpgradeTests-" + UUID().uuidString
    private let now = GroveSample.now
    private let state = TreeSample.state(["t1": 900, "t2": 900, "t3": 900], customs: ["t6"])

    private var folder: URL {
        URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(suite)
    }

    private var fileURL: URL {
        folder.appendingPathComponent(TribeBook.fileName)
    }

    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: folder.path) {
            try FileManager.default.removeItem(at: folder)
        }
    }

    private func book() -> TribeBook {
        TribeBook(folder: folder, defaults: nil)
    }

    private func write(_ text: String, to url: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
    }

    private func text(at url: URL) throws -> String {
        try String(contentsOf: url, encoding: .utf8)
    }

    private func version(at url: URL) throws -> Int? {
        try JSONRead.int(BackupTribe.parsed(text(at: url))?["v"])
    }

    // MARK: 一塊都沒少

    /// 直接跟檔裡的字比，不透過自己的讀法：哪塊地、誰的、第幾棟、什麼時候蓋的都在。
    func test舊檔每一塊每一顆每一筆都讀進來() throws {
        for (name, text) in GroveSaves.all {
            let raw = try XCTUnwrap(BackupTribe.parsed(text))
            let plots = try XCTUnwrap(JSONRead.object(raw["plots"]))
            let sheet = try XCTUnwrap(GroveSample.phone(text))
            XCTAssertEqual(sheet.plots.count, plots.count, name)
            for (index, value) in plots {
                let was = try XCTUnwrap(JSONRead.object(value))
                let plot = try XCTUnwrap(Int(index).flatMap { sheet.plots[$0] }, name)
                XCTAssertEqual(plot.typeId, JSONRead.string(was["typeId"]), name)
                XCTAssertEqual(plot.tier, JSONRead.int(was["tier"]), name)
                XCTAssertEqual(plot.startedAt, JSONRead.number(was["startedAt"]), name)
                XCTAssertEqual(plot.doneAt, JSONRead.number(was["doneAt"]), name)
                let paid = try XCTUnwrap(JSONRead.int(was["paid"]))
                let price = try XCTUnwrap(TribeLand.price(plot))
                XCTAssertEqual(plot.paid, min(paid, price), name)
                XCTAssertNil(plot.item, name)
            }
            let nodes = JSONRead.object(raw["nodes"]) ?? [:]
            XCTAssertEqual(sheet.tree.nodes.keys.sorted(), nodes.keys.sorted(), name)
            let swaps = JSONRead.object(raw["swaps"]) ?? [:]
            XCTAssertEqual(sheet.tree.swaps.keys.sorted(), swaps.keys.sorted(), name)
            XCTAssertTrue(sheet.carry.isEmpty, name)
            XCTAssertNil(sheet.pin, name)
            // 清理舊地塊的答案跟升版前那個函式一樣
            XCTAssertEqual(GroveItem.clean(sheet.plots), TribeLand.clean(sheet.plots), name)
        }
    }

    func test讀三寫四再讀再跟原本的三合一次四份都一樣() throws {
        for (name, text) in GroveSaves.all {
            let old = try XCTUnwrap(GroveSample.phone(text))
            XCTAssertEqual(GroveSample.wire(text), old, name)
            let four = try XCTUnwrap(TribeWire.text(old))
            XCTAssertTrue(four.contains(#""v":4"#), name)
            let again = try XCTUnwrap(GroveSample.wire(four))
            XCTAssertEqual(again, old, name)
            XCTAssertEqual(TribeJoin.merged(again, [old]), old, name)
            XCTAssertEqual(TribeJoin.merged(old, [again]), old, name)
            // 走真的小本子：存成第 4 版、重開
            try write(text, to: fileURL)
            let first = book()
            first.markCardSeen(.chatter)
            XCTAssertEqual(try version(at: fileURL), 4, name)
            let second = book()
            XCTAssertEqual(second.sheet, old, name)
            // 現在的算法前後算出來一樣：倉庫、地、樹
            let was = Tribe.snapshot(state, plots: old.plots, tree: old.tree, now: now)
            let shot = Tribe.snapshot(state, plots: second.plots, tree: second.tree, now: now)
            XCTAssertEqual(shot.stocks, was.stocks, name)
            XCTAssertEqual(shot.plots, was.plots, name)
            XCTAssertEqual(shot.tree, was.tree, name)
            try FileManager.default.removeItem(at: folder)
        }
    }
}
