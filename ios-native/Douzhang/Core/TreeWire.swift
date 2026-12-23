import Foundation

/// 樹的狀態寫成字、從字讀回來：擺法檔（雲端的 tribe.json、備份的 tribe 那一欄）裡的
/// nodes 與 swaps 兩欄，由 TribeWire 叫。純函式。來源不可信：一筆不對只跳過那一筆。
enum TreeWire {
    static let nodesKey = "nodes"
    static let swapsKey = "swaps"

    // MARK: 寫

    /// 有東西才加那一欄：沒點過節點的擺法檔跟以前長得一樣。時刻寫整毫秒。
    static func write(_ log: TreeLog, into object: inout JSONObject) {
        if !log.nodes.isEmpty {
            object[nodesKey] = log.nodes.mapValues { buy -> JSONObject in
                ["parts": buy.parts, "time": buy.time.rounded(.down)]
            }
        }
        if !log.swaps.isEmpty {
            object[swapsKey] = log.swaps.mapValues { swap -> JSONObject in
                ["from": swap.from, "to": swap.into, "gave": swap.gave, "got": swap.got]
            }
        }
    }

    // MARK: 讀

    /// 擺法檔那個物件裡的兩欄；沒有就是空的（第 1、2 版的檔）。讀完過一次 TreeJoin.settled：
    /// 鍵不認得的節點留著（比自己新的版本點的），其他不對的丟掉。
    static func read(_ object: JSONObject) -> TreeLog {
        var log = TreeLog()
        for (text, raw) in JSONRead.object(object[nodesKey]) ?? [:] {
            log.nodes[text] = readBuy(raw)
        }
        for (text, raw) in JSONRead.object(object[swapsKey]) ?? [:] {
            log.swaps[text] = readSwap(raw)
        }
        return TreeJoin.settled(log)
    }

    private static func readBuy(_ value: Any?) -> TreeBuy? {
        guard let object = JSONRead.object(value),
              let parts = TribePurse.read(object["parts"]),
              let time = JSONRead.number(object["time"]) else { return nil }
        return TreeBuy(parts: parts, time: time)
    }

    private static func readSwap(_ value: Any?) -> TreeSwap? {
        guard let object = JSONRead.object(value),
              let from = JSONRead.string(object["from"]),
              let into = JSONRead.string(object["to"]),
              let gave = JSONRead.int(object["gave"]),
              let got = JSONRead.int(object["got"]) else { return nil }
        return TreeSwap(from: from, into: into, gave: gave, got: got)
    }
}
