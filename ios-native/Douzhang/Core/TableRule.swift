import Foundation

/// 匯出表格：一趟一列的 CSV。純函式，存著什麼就寫什麼，沒存的留空格。
/// 開頭帶 BOM，Excel 打開中文才不會亂碼；換行用 CRLF（RFC 4180）。
enum TableRule {
    static let byteMark = "\u{FEFF}"
    private static let lineEnd = "\r\n"
    /// 試算表會把這幾個開頭的格子當公式算；全形的那四個中文版 Excel 也認
    private static let formulaHeads: Set<Unicode.Scalar> = [
        "=", "+", "-", "@", "\t", "\r", "\n", "＝", "＋", "－", "＠",
    ]
    private static let quoteNeeded: Set<Unicode.Scalar> = ["\"", ",", "\r", "\n"]

    static func text(_ state: AppState) -> String {
        var clock = TableClock()
        var lines = [line(Words.tableHeads)]
        for key in state.days.keys.sorted() {
            guard let day = state.days[key] else { continue }
            lines += rows(day, key: key, state: state, clock: &clock).map(line)
        }
        return byteMark + lines.map { $0 + lineEnd }.joined()
    }

    /// 一天的每一趟，照開始的先後。
    private static func rows(
        _ day: DayRecord,
        key: String,
        state: AppState,
        clock: inout TableClock
    ) -> [[String]] {
        var found: [(time: Millis, cells: [String])] = []
        for bean in day.beans {
            let cells = kept(bean, key: key, state: state, clock: &clock)
            found.append((time: bean.start ?? bean.keptAt, cells: cells))
        }
        for entry in day.voids {
            let cells = voided(entry, key: key, state: state, clock: &clock)
            found.append((time: entry.start ?? entry.voidedAt, cells: cells))
        }
        return found.stableSorted { $0.time }.map(\.cells)
    }

    /// 收下的一趟。很舊的資料沒存開始時刻：開始與結束都留空，不倒推。
    private static func kept(
        _ bean: Bean,
        key: String,
        state: AppState,
        clock: inout TableClock
    ) -> [String] {
        let end = bean.start.map { _ in Receipt.span(bean).end }
        return [
            key,
            clock.text(bean.start, zone: bean.zone),
            clock.text(end, zone: bean.zone),
            number(bean.len + bean.flow),
            plain(tagName(state, bean.typeId)),
            plain(bean.doing),
            plain(bean.clue),
            Words.tableKept,
            "",
            jots(bean.notes),
            jots(bean.pings),
        ]
    }

    /// 作廢的一趟：結束是作廢那一刻，分鐘是做到第幾分鐘，那一行字放在筆記。
    private static func voided(
        _ entry: VoidEntry,
        key: String,
        state: AppState,
        clock: inout TableClock
    ) -> [String] {
        [
            key,
            clock.text(entry.start, zone: entry.zone),
            clock.text(entry.voidedAt, zone: entry.zone),
            String(entry.minute),
            plain(tagName(state, entry.typeId)),
            plain(entry.doing),
            plain(entry.text),
            Words.tableVoided,
            plain(entry.reason),
            jots(entry.notes),
            jots(entry.pings),
        ]
    }

    /// 很舊的資料沒存標籤：留空，不照畫面上的算法算給第一個。
    private static func tagName(_ state: AppState, _ typeId: String) -> String {
        typeId.isEmpty ? "" : Machine.typeOf(state, typeId).name
    }

    /// 記一筆的幾筆放同一格。沒寫字的也要看得出有那一筆。
    private static func jots(_ list: [String]) -> String {
        let words = list.map { $0.isEmpty ? Words.tableJotBlank : $0 }
        return plain(words.joined(separator: Words.tableJotJoin))
    }

    /// 小數最多兩位，整數不帶小數點。不轉 Int：匯入檔的怪數字太大會當掉。
    private static func number(_ minutes: Double) -> String {
        String(format: "%.10g", (minutes * 100).rounded() / 100)
    }

    // MARK: 一格、一列

    /// 使用者打的字：開頭像公式的前面加一撇，試算表就當文字。前面的空白不算開頭。
    /// 用 unicodeScalars 看：「=」後面黏著組合符號時，整個字元就不等於「=」了。
    static func plain(_ text: String) -> String {
        let scalars = text.unicodeScalars
        let head = scalars.first { $0 != " " && $0 != "\u{3000}" }
        guard let head, formulaHeads.contains(head) else { return text }
        return "'" + text
    }

    /// 有逗號、引號、換行的整格用引號包起來，裡面的引號寫兩次。
    /// 一樣看 unicodeScalars：CRLF 在 Swift 是一個字元，直接找 "\n" 找不到。
    static func cell(_ text: String) -> String {
        guard text.unicodeScalars.contains(where: quoteNeeded.contains) else { return text }
        var inside = String.UnicodeScalarView()
        for scalar in text.unicodeScalars {
            if scalar == "\"" {
                inside.append(scalar)
            }
            inside.append(scalar)
        }
        return "\"" + String(inside) + "\""
    }

    private static func line(_ cells: [String]) -> String {
        cells.map(cell).joined(separator: ",")
    }
}

/// 時刻寫成「2026-12-28 23:50」：帶日期，跨午夜的才看得懂。照那一趟開始時的時區。
/// 幾千筆都是同一兩個時區，日曆建過就留著用。
struct TableClock {
    private var known: [String: Calendar] = [:]

    mutating func text(_ time: Millis?, zone: String?) -> String {
        guard let time else { return "" }
        let units: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute]
        let parts = calendar(zone).dateComponents(units, from: Store.date(time))
        let year = Store.zeroPadded(parts.year ?? 0, width: 4)
        let month = Store.zeroPadded(parts.month ?? 0, width: 2)
        let day = Store.zeroPadded(parts.day ?? 0, width: 2)
        let hour = Store.zeroPadded(parts.hour ?? 0, width: 2)
        let minute = Store.zeroPadded(parts.minute ?? 0, width: 2)
        return "\(year)-\(month)-\(day) \(hour):\(minute)"
    }

    private mutating func calendar(_ zone: String?) -> Calendar {
        let key = zone ?? ""
        if let found = known[key] {
            return found
        }
        var made = Store.localCalendar()
        if let zone, let place = TimeZone(identifier: zone) {
            made.timeZone = place
        }
        known[key] = made
        return made
    }
}
