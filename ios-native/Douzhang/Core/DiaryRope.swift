import Foundation

/// 日記的繩上的一條。收下的一趟與作廢帶原本那一筆：畫面要開那天的收據、算換到幾份都靠它。
/// 樹上的只帶是哪一顆、貼紙只帶編號，名字由畫面去拿。
enum DiaryKnot: Equatable {
    case trip(Bean)
    case voided(VoidEntry)
    case era(TribeEra, time: Millis)
    case built(TribeRaise)
    /// 還在蓋的工地，裡面的 time 是動工那一刻。蓋好之後只剩 built 那一條，不會兩條都在
    case started(TribeRaise)
    /// 蓋法、技術、祭典、合
    case learned(TreeKey, time: Millis)
    /// 貼紙的編號。連著拿到的幾張併成一條：更新或匯入那一次是一起補記的，一張一條會把那天的專注擠掉
    case sticker([String], time: Millis)

    /// 排在繩上的時刻。一趟用收下那一刻：跟一天的收據同一個排法，
    /// 新時代才會緊跟在讓它到達的那一趟後面。
    var time: Millis {
        switch self {
        case let .trip(bean): bean.keptAt
        case let .voided(entry): entry.voidedAt
        case let .era(_, time): time
        case let .built(raise): raise.time
        case let .started(raise): raise.time
        case let .learned(_, time): time
        case let .sticker(_, time): time
        }
    }
}

/// 繩上的一天。key 是日期鍵，跟 AppState.days 的鍵同一種。
struct DiaryDay: Equatable, Identifiable {
    var key: String
    /// 早的在上
    var knots: [DiaryKnot]
    /// 那天收下幾趟、作廢幾筆。換到幾份不在這裡算：那個算法住在畫面那一層
    var trips: Int
    var voids: Int

    var id: String {
        key
    }

    /// 有作廢、一趟都沒收下
    var isVoidOnly: Bool {
        trips == 0 && voids > 0
    }
}

/// 部落那一邊要排進繩上的資料。部落關掉時整包不傳。
struct DiaryTribe: Equatable {
    /// TribeBook.plots（已清理過）
    var plots: [Int: TribePlot]
    /// TribeBook.tree
    var tree = TreeLog()
    /// 貼紙編號 → 拿到的時刻。成就本只存在這支手機、又碰得到畫面的框架，由呼叫端拿出來傳
    var stickers: [String: Date] = [:]
}

/// 日記的繩：專注、作廢與部落的事照時刻排成一條，一天一段，新的那天在上，沒有事的日子不列。
/// 純函式，只讀不寫。不用 Tribe.history：它只留最近幾十條。
/// 每次送物資沒有記時刻、換物資這一輪不寫，所以都不在繩上。
enum DiaryRope {
    private typealias Placed = (day: String, knot: DiaryKnot)

    /// tribe 不傳就只有專注與作廢。收下的一趟、作廢算在紀錄本來記的那一天，不另外算。
    static func days(_ state: AppState, tribe: DiaryTribe? = nil) -> [DiaryDay] {
        var found: [String: [DiaryKnot]] = [:]
        for (key, record) in state.days where Receipt.hasRecord(record) {
            found[key] = record.beans.map { DiaryKnot.trip($0) }
                + record.voids.map { DiaryKnot.voided($0) }
        }
        let extra = tribe.map { side(state, $0) } ?? []
        for item in extra {
            found[item.day, default: []].append(item.knot)
        }
        // 一天排一次，幾千趟也只是各排各的那幾條
        return found.keys.sorted(by: >).map { key -> DiaryDay in
            let record = state.days[key]
            return DiaryDay(
                key: key,
                knots: merged((found[key] ?? []).stableSorted { stamp($0.time) }),
                trips: record?.beans.count ?? 0,
                voids: record?.voids.count ?? 0
            )
        }
    }

    /// 排好之後，中間沒有隔著別的事的幾張貼紙併成一條，時刻用第一張的。
    private static func merged(_ knots: [DiaryKnot]) -> [DiaryKnot] {
        knots.reduce(into: []) { row, knot in
            guard case let .sticker(names, _) = knot,
                  case let .sticker(before, time)? = row.last
            else {
                row.append(knot)
                return
            }
            row[row.count - 1] = .sticker(before + names, time: time)
        }
    }

    /// 部落那一邊的事各自算在哪一天。放進來的順序就是同一刻的先後。
    private static func side(_ state: AppState, _ tribe: DiaryTribe) -> [Placed] {
        let knots = raised(state, tribe.plots) + learned(tribe.tree) + stickers(tribe.stickers)
        return eras(state) + knots.compactMap { knot -> Placed? in
            dayKey(knot.time).map { (day: $0, knot: knot) }
        }
    }

    /// 到了新時代。寫在讓它到達的那一趟那天：那一趟記在開始那天，收下時可能已經過了午夜，
    /// 照時刻另外算會跟那一趟分在兩天。
    private static func eras(_ state: AppState) -> [Placed] {
        let keys = state.days.keys.sorted()
        return Tribe.eraEvents(Tribe.sortedBeans(state)).compactMap { event -> Placed? in
            guard case let .era(era, time) = event else { return nil }
            // 時代最多四個，各翻一次紀錄
            let home = keys.first { key in
                state.days[key]?.beans.contains { $0.keptAt == time } ?? false
            }
            return (home ?? dayKey(time)).map { (day: $0, knot: DiaryKnot.era(era, time: time)) }
        }
    }

    /// 蓋好的每一樣、還在蓋的每個工地。
    /// 工地借 builtEvents 的寫法（名字那幾條規矩只留一份）：把動工那一刻當成付滿那一刻餵進去。
    private static func raised(_ state: AppState, _ plots: [Int: TribePlot]) -> [DiaryKnot] {
        let sites = plots.filter { $0.value.doneAt == nil }.mapValues { plot -> TribePlot in
            var site = plot
            site.doneAt = plot.startedAt
            return site
        }
        return raises(state, plots).map { DiaryKnot.built($0) }
            + raises(state, sites).map { DiaryKnot.started($0) }
    }

    private static func raises(_ state: AppState, _ plots: [Int: TribePlot]) -> [TribeRaise] {
        Tribe.builtEvents(state, plots).compactMap { event -> TribeRaise? in
            guard case let .built(raise) = event else { return nil }
            return raise
        }
    }

    /// 樹上點亮的每一顆。不認得的鍵（比自己新的版本寫的）叫不出名字，不列。
    /// 鍵先排過，同一刻的幾顆每次先後才相同。
    private static func learned(_ tree: TreeLog) -> [DiaryKnot] {
        tree.nodes.keys.sorted().compactMap { text -> DiaryKnot? in
            guard let key = TreeKey(text), let buy = tree.nodes[text] else { return nil }
            return DiaryKnot.learned(key, time: buy.time)
        }
    }

    private static func stickers(_ unlocked: [String: Date]) -> [DiaryKnot] {
        unlocked.keys.sorted().compactMap { name -> DiaryKnot? in
            guard let date = unlocked[name] else { return nil }
            return .sticker([name], time: date.timeIntervalSince1970 * Params.msPerSecond)
        }
    }

    /// 這一刻算哪一天：跟紀錄同一個切法。壞掉的時刻（手改過的檔）排不進哪一天，不列。
    private static func dayKey(_ time: Millis) -> String? {
        Params.cloudTimes.contains(time) ? Store.dayKey(time) : nil
    }

    /// 排序用的時刻。壞掉的（NaN、無限大）當 0，排序才不會亂。
    private static func stamp(_ time: Millis) -> Double {
        time.isFinite ? time : 0
    }
}
