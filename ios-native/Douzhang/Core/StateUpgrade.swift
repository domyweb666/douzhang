import Foundation

/// 讀檔之後補的四件事（規格在 .analytics/04-資料結構.md）。格式 v2：
/// 沒有編號的紀錄補編號、每筆放回「開始那天」的格子、讀出刪掉的標籤；格式 v3：標籤補「幾時改過」。
/// 都是純函式：同一份資料每次讀出來結果一樣，讀進來再寫出去也一樣。
enum StateUpgrade {
    // MARK: 編號

    /// 舊資料沒有編號：照開始時刻（沒有就照收下、作廢的時刻）補一個。同一份檔裡撞到就加序號。
    static func numbered(_ days: [String: DayRecord]) -> [String: DayRecord] {
        var used = Set(days.values.flatMap { $0.beans.map(\.id) + $0.voids.map(\.id) })
        var next = days
        for key in days.keys.sorted() {
            guard var record = next[key] else { continue }
            for index in record.beans.indices where record.beans[index].id.isEmpty {
                let bean = record.beans[index]
                record.beans[index].id = fresh(bean.start ?? bean.keptAt, used: &used)
            }
            for index in record.voids.indices where record.voids[index].id.isEmpty {
                let entry = record.voids[index]
                record.voids[index].id = fresh(entry.start ?? entry.voidedAt, used: &used)
            }
            next[key] = record
        }
        return next
    }

    /// 進行中那顆沒有編號（舊版開始的）：照它的開始時刻補，跟新開始的同一種寫法。
    static func numbered(_ current: Current?) -> Current? {
        guard case var .focus(run)? = current, run.id.isEmpty else { return current }
        run.id = Store.recordId(run.startedAt)
        return .focus(run)
    }

    private static func fresh(_ time: Millis, used: inout Set<String>) -> String {
        let base = Store.recordId(time)
        var candidate = base
        var count = 1
        while used.contains(candidate) {
            count += 1
            candidate = "\(base)-\(count)"
        }
        used.insert(candidate)
        return candidate
    }

    // MARK: 哪一天

    /// 每筆放回它開始那天的格子。「哪一天」不照檔案裡的鍵，照開始時刻與當時的時區算（Store.dayKey），
    /// 所以以後改換日時間不用動資料。沒有時區的舊紀錄留在原本的格子：那個鍵是當時當地日期唯一的紀錄。
    static func regrouped(_ days: [String: DayRecord]) -> [String: DayRecord] {
        var next: [String: DayRecord] = [:]
        for key in days.keys.sorted() {
            guard let record = days[key] else { continue }
            // 原本的格子留著（就算搬空了）：讀進來再寫出去才會一模一樣
            next[key] = next[key] ?? DayRecord()
            for bean in record.beans {
                let day = home(bean.start, zone: bean.zone) ?? key
                next[day, default: DayRecord()].beans.append(bean)
            }
            for entry in record.voids {
                let day = home(entry.start, zone: entry.zone) ?? key
                next[day, default: DayRecord()].voids.append(entry)
            }
        }
        return next
    }

    /// 有開始時刻、也有認得的時區才算得出來；缺一個就回 nil（留在原本的格子）。
    static func home(_ start: Millis?, zone: String?) -> String? {
        guard let start, let zone, TimeZone(identifier: zone) != nil else { return nil }
        return Store.dayKey(start, zone: zone)
    }

    // MARK: 刪掉的標籤

    /// 讀出刪掉的標籤。跟現有標籤同編號的不要（同一個標籤不會又在又被刪）。
    static func readRemoved(_ value: Any?, live: [TagType]) -> [RemovedTag] {
        let liveIds = Set(live.map(\.id))
        var list: [RemovedTag] = []
        for raw in JSONRead.objects(value) {
            guard let type = StateDecoding.readTagTypes([raw]).first,
                  !liveIds.contains(type.id) else { continue }
            list.append(RemovedTag(type: type, removedAt: JSONRead.number(raw["removedAt"]) ?? 0))
        }
        return list
    }

    // MARK: 標籤幾時改過

    /// 改過、但不知道幾時改的：比沒動過的預設（0）大，比任何真的時刻小。
    static let unknownTagMod: Millis = 1
    /// 2001 到 2286 年的毫秒時刻都是 13 位。卡位數才不會把 t9 這種舊編號當成 9 毫秒改的
    private static let millisDigits = 13
    /// 12-09 以前新安裝的第一個標籤叫「專注」，舊檔（v1、v2）都是那時寫的：沒動過的它也算沒動過，
    /// 不然換了預設名字，它會變成「改過」，別台在 v1 刪掉的 t1 會被它救回來。是比對舊資料用的字，不上畫面
    private static let oldFirstPreset = TagType(
        id: "t1",
        name: "專注",
        len: Params.presetLengths[0],
        color: Params.presetColors[0]
    )

    /// 檔裡有就照檔裡的（負的當沒有）。沒有的（v1、v2）：跟預設一模一樣＝沒動過；
    /// 自己加的標籤編號就是加的時刻；其他只知道改過。type 是還沒填 mod 的那個。
    static func tagMod(_ type: TagType, stored: Millis?) -> Millis {
        if let stored, stored >= 0 {
            return stored
        }
        if Store.presetTypes.contains(type) || type == oldFirstPreset {
            return 0
        }
        return addedAt(type.id) ?? unknownTagMod
    }

    /// 自己加的標籤編號是 t 加按下那一刻的毫秒（SettingsLogic.addType）；不是這種寫法就回 nil。
    private static func addedAt(_ id: String) -> Millis? {
        let digits = id.dropFirst()
        guard id.first == "t", digits.count == millisDigits,
              digits.allSatisfy(\.isNumber) else { return nil }
        return Millis(digits)
    }
}
