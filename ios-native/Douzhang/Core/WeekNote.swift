import Foundation

/// 一個標籤用某個長度，那四週各是怎麼結束的（M2）。
struct WeekLength: Equatable {
    var typeId: String
    var len: Double
    var outcome: LengthOutcome
}

/// 一個時段收下幾趟、作廢幾趟（M14）。
struct WeekPart: Equatable {
    var part: DayPart
    var kept = 0
    var voided = 0

    var total: Int {
        kept + voided
    }
}

/// 作廢停在原訂長度的前段、中間、後段各幾趟（M15）。
struct WeekVoids: Equatable {
    var early = 0
    var middle = 0
    var late = 0

    var total: Int {
        early + middle + late
    }
}

/// 週報的一則觀察。只有計數，不下結論。
enum WeekFinding: Equatable {
    case length(WeekLength)
    /// 兩個時段，照一天的先後，不照哪個比較好
    case parts(WeekPart, WeekPart)
    case voids(WeekVoids)

    /// 三則裡的哪一則：同一則四週內不重複，靠它認
    enum Kind {
        case length, parts, voids
    }

    var kind: Kind {
        switch self {
        case .length: .length
        case .parts: .parts
        case .voids: .voids
        }
    }
}

/// 那一週觀察那一格放什麼。
enum WeekNote: Equatable {
    case found(WeekFinding)
    /// 三則都不到門檻：寫「再多做幾趟，這裡會多一句」
    case notEnough
    /// 斷了一陣子回來的那週，或過門檻的都在這四週講過了：整格不放
    case quiet
}

/// 每一週的觀察要挑哪一則。純函式，只讀紀錄，不存任何東西：
/// 從第一週往後一週一週挑，前幾週講過什麼每次都重走一遍。一週只看到那一週為止的紀錄，
/// 所以之後再做幾趟、改標籤長度，都不會改到以前那幾週的句子。
enum WeekNotes {
    /// 週一的日期鍵 → 那一格放什麼。沒有收下任何一趟的週沒有週報，不在裡面。
    static func all(_ state: AppState) -> [String: WeekNote] {
        let trail = WeekTrail(state)
        var told: [WeekFinding.Kind: Int] = [:]
        var notes: [String: WeekNote] = [:]
        for week in trail.kept {
            let key = DayKeys.shiftWeek(trail.origin, weeks: week)
            guard !trail.returned.contains(week) else {
                notes[key] = .quiet
                continue
            }
            let found = findings(trail.window(until: week))
            let fresh = found.first { finding in
                told[finding.kind].map { week - $0 >= Params.Week.restWeeks } ?? true
            }
            if let fresh {
                told[fresh.kind] = week
                notes[key] = .found(fresh)
            } else {
                notes[key] = found.isEmpty ? .notEnough : .quiet
            }
        }
        return notes
    }

    /// 過門檻的每一則，照順序：長度、時段、作廢停在哪。
    static func findings(_ trips: ArraySlice<WeekTrip>) -> [WeekFinding] {
        [
            length(trips).map { WeekFinding.length($0) },
            parts(trips).map { WeekFinding.parts($0.0, $0.1) },
            voids(trips).map { WeekFinding.voids($0) },
        ]
        .compactMap { $0 }
    }

    /// 每個標籤看它那時候的長度（四週裡最後一趟用的），滿 5 趟才算；好幾個都滿就取趟數最多的。
    /// 不用設定裡現在的長度：改了長度，以前那幾週的句子會跟著變。
    private static func length(_ trips: ArraySlice<WeekTrip>) -> WeekLength? {
        let known = trips.filter { $0.isLengthKnown }
        var best: WeekLength?
        var bestLast = 0.0
        // 編號先排過：一樣多又同一刻的，每次挑到的才是同一個
        for typeId in Set(known.map(\.typeId)).sorted() {
            let mine = known.filter { $0.typeId == typeId }
            guard let last = mine.max(by: { $0.start < $1.start }), let len = last.len else {
                continue
            }
            let outcome = outcome(mine.filter { $0.len == len })
            guard outcome.total >= Params.Insight.lengthMin else { continue }
            let most = best?.outcome.total ?? 0
            if outcome.total > most || (outcome.total == most && last.start > bestLast) {
                best = WeekLength(typeId: typeId, len: len, outcome: outcome)
                bestLast = last.start
            }
        }
        return best
    }

    private static func outcome(_ trips: [WeekTrip]) -> LengthOutcome {
        var found = LengthOutcome()
        for trip in trips {
            switch trip.ending {
            case let .kept(bean): found.add(bean)
            case let .voided(minute): found.voidMinutes.append(minute)
            }
        }
        found.voidMinutes.sort()
        return found
    }

    /// 夠多趟、跨得夠久的時段裡，收下比例最高與最低的那兩段；差不到三成就沒有。
    private static func parts(_ trips: ArraySlice<WeekTrip>) -> (WeekPart, WeekPart)? {
        let solid = DayPart.allCases.compactMap { part($0, trips) }
        guard let high = solid.max(by: { isLower($0, $1) }),
              let low = solid.min(by: { isLower($0, $1) }) else { return nil }
        // 用整數比，剛好差三成的才不會被小數吃掉
        let gap = high.kept * low.total - low.kept * high.total
        guard gap * 10 >= Params.Week.partGapTenths * high.total * low.total else { return nil }
        let pair = solid.filter { $0.part == high.part || $0.part == low.part }
        guard pair.count == 2 else { return nil }
        return (pair[0], pair[1])
    }

    private static func isLower(_ one: WeekPart, _ two: WeekPart) -> Bool {
        one.kept * two.total < two.kept * one.total
    }

    private static func part(_ part: DayPart, _ trips: ArraySlice<WeekTrip>) -> WeekPart? {
        let mine = trips.filter { $0.part == part }
        guard let first = mine.first, let last = mine.last,
              mine.count >= Params.Week.partTrips,
              last.day - first.day + 1 >= Params.Week.partDays else { return nil }
        let voided = mine.filter(\.isVoided).count
        return WeekPart(part: part, kept: mine.count - voided, voided: voided)
    }

    /// 沒有原訂長度的舊作廢不算。
    private static func voids(_ trips: ArraySlice<WeekTrip>) -> WeekVoids? {
        var found = WeekVoids()
        for trip in trips {
            guard case let .voided(minute) = trip.ending, let len = trip.len, len > 0 else {
                continue
            }
            let spot = Double(minute * Params.Week.voidParts)
            if spot < len {
                found.early += 1
            } else if spot < len * 2 {
                found.middle += 1
            } else {
                found.late += 1
            }
        }
        return found.total >= Params.Week.voidTrips ? found : nil
    }
}
