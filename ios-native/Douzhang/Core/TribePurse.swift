import Foundation

/// 存檔裡「哪個標籤付了幾份」那份明細收不收、怎麼比：樹上點亮的、以前的出門紀錄與地塊都用它。
enum TribePurse {
    static func isSound(_ parts: [String: Int]) -> Bool {
        parts.count <= Params.cloudPartsMost && parts.allSatisfy { typeId, amount in
            !typeId.isEmpty && typeId.count <= Params.cloudTribeIdChars
                && Params.cloudPart.contains(amount)
        }
    }

    /// 從檔案讀。有一項不對回 nil。
    static func read(_ value: Any?) -> [String: Int]? {
        guard let object = JSONRead.object(value) else { return nil }
        var parts: [String: Int] = [:]
        for (typeId, raw) in object {
            guard let amount = JSONRead.int(raw) else { return nil }
            parts[typeId] = amount
        }
        return isSound(parts) ? parts : nil
    }

    /// 比大小用的字，照標籤編號排。
    static func words(_ parts: [String: Int]) -> [String] {
        parts.keys.sorted { SyncJoin.precedes($0, $1) }.map { "\($0):\(parts[$0] ?? 0)" }
    }
}
