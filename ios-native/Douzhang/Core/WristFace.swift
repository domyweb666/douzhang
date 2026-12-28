import Foundation

/// 錶上這一刻該畫的那一面。照手機最後傳來的那一份與現在幾點算，手機不在旁邊也照樣走。純函式。
enum WristFace: Equatable {
    /// 從來沒收到過手機的東西
    case empty
    /// 沒有完整版
    case locked
    case idle
    case focus(WristSpan)
    case bell(WristSpan)
    case rest(WristSpan)

    static func now(_ card: WristCard?, at time: Millis) -> WristFace {
        guard let card else { return .empty }
        guard card.hasFull else { return .locked }
        guard let span = card.span else { return .idle }
        switch card.stage {
        case .idle:
            return .idle
        case .focus:
            return running(span, at: time)
        case .rest:
            guard let endAt = span.endAt, time >= endAt else { return .rest(span) }
            // 休息完自動開始：手機在背景也是照這兩個時刻算，兩邊對得上
            guard let next = card.next, time >= next.startAt else { return .idle }
            return running(next, at: time)
        }
    }

    private static func running(_ span: WristSpan, at time: Millis) -> WristFace {
        guard let endAt = span.endAt, time >= endAt else { return .focus(span) }
        return .bell(span)
    }

    /// 這一段的記號。錶按下時帶著它，手機用自己的狀態算一次，一樣才做。
    /// 計時中與響了同一個記號：是同一趟；再做一下會換結束時刻，就是新的記號。
    var mark: String {
        switch self {
        case .empty, .locked: ""
        case .idle: "idle"
        case let .focus(span), let .bell(span): Self.mark("f", span)
        case let .rest(span): Self.mark("r", span)
        }
    }

    private static func mark(_ head: String, _ span: WristSpan) -> String {
        // 不轉 Int：舊款錶裝不下
        let start = String(format: "%.0f", span.startAt)
        let end = span.endAt.map { String(format: "%.0f", $0) } ?? ""
        return "\(head)\(start)-\(end)"
    }

    /// 在數的那一段（要一秒重畫一次）；不倒數的是 nil。
    var counting: WristSpan? {
        switch self {
        case let .focus(span): span
        case let .rest(span): span.endAt == nil ? nil : span
        case .empty, .locked, .idle, .bell: nil
        }
    }
}

/// 倒數的字與進度，跟手機同一種進位（WristFaceTests 會對 TimeText）。
enum WristText {
    static func left(_ span: WristSpan, at time: Millis) -> Millis {
        max(0, (span.endAt ?? time) - time)
    }

    private static func wholeSeconds(_ left: Millis) -> Int {
        max(0, Int((left / WristLimit.msPerSecond).rounded(.up)))
    }

    /// 「m:ss」
    static func clock(_ left: Millis) -> String {
        let total = wholeSeconds(left)
        let seconds = total % WristLimit.secondsPerMinute
        let tail = String(format: "%02d", seconds)
        return "\(total / WristLimit.secondsPerMinute):\(tail)"
    }

    /// 還剩幾分，不滿一分算一分：螢幕變暗時一分鐘才重畫一次，不寫秒
    static func minutes(_ left: Millis) -> Int {
        let total = Double(wholeSeconds(left))
        return Int((total / Double(WristLimit.secondsPerMinute)).rounded(.up))
    }

    /// 走了多少（0–1）
    static func part(_ span: WristSpan, at time: Millis) -> Double {
        guard let endAt = span.endAt, endAt > span.startAt else { return 0 }
        return min(1, max(0, (time - span.startAt) / (endAt - span.startAt)))
    }
}

/// 收到一份新的要不要換上：回信與背景傳的那份可能前後顛倒，舊的不准蓋掉新的。
enum WristSync {
    static func newer(_ last: WristNote?, _ next: WristNote, now: Millis) -> WristNote {
        guard let last, next.madeAt < last.madeAt else { return next }
        // 手上那份的時刻在未來：手機的時鐘往回撥過，照新來的
        return last.madeAt > now + WristLimit.waitMs ? next : last
    }
}

/// 到點那一下只震一次。錶自己在畫面上數到、手機的通知轉過來，兩個先到的算。
struct WristBuzz {
    private var last = ""

    /// 剛過的那個到點（計時走完、休息完）：哪一段、過了多久。沒有是 nil。
    static func passed(_ card: WristCard?, at time: Millis) -> (mark: String, ago: Millis)? {
        guard let card, card.hasFull, let span = card.span, card.stage != .idle else { return nil }
        let first = card.stage == .focus ? WristFace.focus(span) : .rest(span)
        let ends = [(first, span), (WristFace.focus(card.next ?? span), card.next)]
        var found: (mark: String, ago: Millis)?
        for (face, part) in ends {
            if let endAt = part?.endAt, time >= endAt {
                found = (face.mark, time - endAt)
            }
        }
        return found
    }

    /// 現在該不該震。該震就記下來，同一段不會再震第二次。
    mutating func take(_ card: WristCard?, at time: Millis) -> Bool {
        guard let end = Self.passed(card, at: time), end.ago < WristLimit.buzzMs,
              end.mark != last else { return false }
        last = end.mark
        return true
    }

    /// 手機的通知轉過來了，要不要讓它響。晚到也響（手腕放下時錶自己沒有震）；
    /// 對不上哪個到點（狀態還沒傳到）也響：寧可響，不要漏。
    mutating func hear(_ card: WristCard?, at time: Millis) -> Bool {
        guard let end = Self.passed(card, at: time) else { return true }
        guard end.mark != last else { return false }
        last = end.mark
        return true
    }
}
