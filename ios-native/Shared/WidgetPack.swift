import Foundation

/// 一個顏色的淺色、深色兩個色碼（0xRRGGBB）。app 從 Tokens 抄來，小工具只把色碼變回顏色。
struct WidgetTint: Codable, Hashable {
    var light: UInt32
    var dark: UInt32
}

/// 小工具用到的顏色。擴充編不進 Tokens，由 app 抄進那一包（Core/WidgetPlan）。
struct WidgetInks: Codable, Hashable {
    /// 小的那張：土棕底（icon 的底色）、上面的字、次要的字
    var soil: WidgetTint
    var onSoil: WidgetTint
    var onSoilSub: WidgetTint
    /// 中的那張下面那條紙：紙、線、字、次要的字
    var paper: WidgetTint
    var line: WidgetTint
    var ink: WidgetTint
    var inkSub: WidgetTint
    /// 開始鈕的底與字
    var button: WidgetTint
    var onButton: WidgetTint
    /// 進度條走過的、還沒走的
    var bar: WidgetTint
    var track: WidgetTint
    /// 部落的小圖還沒有時，小工具自己畫的天、地、地面上緣
    var sky: WidgetTint
    var ground: WidgetTint
    var ridge: WidgetTint
    /// 營火每個字的顏色（鍵是 LogoFireGrid 裡的那個字）
    var fire: [String: WidgetTint]
}

/// 小工具上的固定字，app 從 Words 抄來。
struct WidgetWords: Codable, Hashable {
    var appName: String
    var today: String
    /// 數字後面的「分」
    var minute: String
    /// 「剩 24 分」的「剩」
    var left: String
    var start: String
    /// 到點了還沒收
    var ripe: String
    /// 兩段字中間的「・」
    var dot: String
}

/// 今天做了多久。app 先寫好要寫的字，小工具不自己算。
struct WidgetToday: Codable, Hashable {
    /// 點陣數字寫的：滿一小時「1:20」、不滿「20」
    var digits: String
    /// 不滿一小時：數字後面接「分」
    var hasUnit: Bool
    /// 句子寫的：「1 小時 20 分」
    var long: String
    /// 「3 趟」
    var trips: String
    /// 這幾個數字到哪一刻為止（今天結束）：過了就當今天還沒做
    var until: Date
}

/// 小工具這一刻畫哪一種。
enum WidgetFace: Hashable {
    /// 還沒開始、休息中。starts＝放不放開始鈕（跟動態島那張卡同一條規則）
    case idle(starts: Bool)
    /// 專注中：剩幾分（往上取整）、走了幾成
    case focus(left: Int, part: Double)
    /// 到點了還沒收
    case ripe

    var isFocus: Bool {
        if case .focus = self {
            return true
        }
        return false
    }
}

/// app 寫給小工具的那一包：放在 App Group 資料夾的一個 JSON（WidgetStore）。
/// 哪一態、起訖時刻用現成的 LiveCard；今天多久、在做什麼、字與色碼另外帶。
struct WidgetPack: Codable, Hashable {
    var card: LiveCard
    /// 這一趟在做什麼；沒填是空的（畫的時候換成標籤名）
    var doing: String
    /// 今天還沒做過是 nil：不寫數字，不出現 0
    var today: WidgetToday?
    var words: WidgetWords
    var inks: WidgetInks
}

extension WidgetPack {
    private static let secondsPerMinute: TimeInterval = 60
    /// 剛好整分鐘的那一刻算下來可能多出一點點，往上取整之前先扣掉
    private static let slack: TimeInterval = 0.001
    /// 專注中一分鐘排一筆，最多排這麼多筆（從到點往回數）：系統一條時間軸放不了太多
    static let mostMoments = 240

    /// 這一刻畫哪一種。到點之後沒人重寫這一包，自己換成下一態（LiveCard.shown）。
    func face(at date: Date) -> WidgetFace {
        let shown = card.shown(at: date, isStale: false)
        switch shown {
        case .focus:
            guard let endAt = card.endAt else { return .idle(starts: false) }
            let whole = endAt.timeIntervalSince(min(card.startAt ?? endAt, endAt))
            let rest = max(0, endAt.timeIntervalSince(date))
            let minutes = ((rest - Self.slack) / Self.secondsPerMinute).rounded(.up)
            let part = whole > 0 ? min(1, max(0, 1 - rest / whole)) : 1
            return .focus(left: max(1, Int(minutes)), part: part)
        case .bell:
            return .ripe
        case .rest, .idle:
            return .idle(starts: card.startsFrom(shown))
        }
    }

    /// 這一刻今天的數字還算不算數：過了半夜就當今天還沒做。
    func shownToday(at date: Date) -> WidgetToday? {
        guard let kept = today, date < kept.until else { return nil }
        return kept
    }

    /// 時間軸要排哪幾刻：現在、專注中每過一分鐘、到點、今天結束。由早到晚，不重複。
    func moments(from now: Date) -> [Date] {
        var found: Set<Date> = [now]
        if let endAt = card.endAt, endAt > now, card.stage == .focus || card.stage == .rest {
            if card.stage == .focus {
                let whole = (endAt.timeIntervalSince(now) / Self.secondsPerMinute).rounded(.down)
                for back in stride(from: min(Int(whole), Self.mostMoments), to: 0, by: -1) {
                    found.insert(endAt.addingTimeInterval(-Double(back) * Self.secondsPerMinute))
                }
            }
            found.insert(endAt)
        }
        if let until = today?.until, until > now {
            found.insert(until)
        }
        return found.sorted()
    }

    /// 專注中下面那一行：在做什麼，沒填是標籤名。
    var doingLine: String {
        doing.isEmpty ? card.name : doing
    }

    /// 「剩 24 分」
    func leftLine(_ left: Int) -> String {
        "\(words.left) \(left) \(words.minute)"
    }

    /// 一句話講完這一張：鎖定畫面時間上面那一行寫它，讀屏也念它。
    func line(_ face: WidgetFace, today: WidgetToday?) -> String {
        switch face {
        case let .focus(left, _):
            return doingLine + words.dot + leftLine(left)
        case .ripe:
            return card.name + words.dot + words.ripe
        case .idle:
            guard let today else { return words.appName }
            return words.appName + words.dot + words.today + " " + today.long
        }
    }
}
