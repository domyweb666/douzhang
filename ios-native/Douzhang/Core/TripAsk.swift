import Foundation

/// 一題提問：兩個選項，各得到什麼。題目與選項的字在 WordsTrip。
struct TripQuestion: Equatable, Sendable {
    var id: Int
    var options: [[TripPerk]]
}

/// 手上的一樣東西與到手的那一刻。
struct TripGot: Equatable {
    var item: TripItem
    var time: Millis
}

/// 全部答案加起來得到的。
struct TripGains: Equatable {
    var folk = 0
    /// 紀念物，照得到的先後
    var keeps: [TripGot] = []
    var hints: Set<TripPlace> = []
    var tales: [TripTale] = []
}

/// 村民來問的事：固定照順序，一次一題，沒有隨機。純函式。
enum TripAsk {
    /// 第二題兩個選項都會拿到第一題剩下那樣，那要看第一題選了哪個，不寫在這裡（perks 會補上）。
    static let all: [TripQuestion] = [
        TripQuestion(id: 1, options: [[.keep(.blade)], [.keep(.jar)]]),
        TripQuestion(id: 2, options: [[.folk], [.tale(2)]]),
        TripQuestion(id: 3, options: [[.folk], [.hint(.river)]]),
        TripQuestion(id: 4, options: [[.tale(4)], [.folk]]),
        TripQuestion(id: 5, options: [[.hint(.forest)], [.tale(5)]]),
        TripQuestion(id: 6, options: [[.folk], [.hint(.forest)]]),
        TripQuestion(id: 7, options: [[.tale(7)], [.keep(.feather)]]),
        TripQuestion(id: 8, options: [[.hint(.mountain)], [.tale(8)]]),
        TripQuestion(id: 9, options: [[.tale(9)], [.folk]]),
        TripQuestion(id: 10, options: [[.keep(.cane)], [.folk]]),
        TripQuestion(id: 11, options: [[.tale(11)], [.folk]]),
        TripQuestion(id: 12, options: [[.keep(.riverFlag)], [.keep(.mountainFlag)]]),
    ]
    /// 拿第一題剩下那樣的題號
    private static let restAsk = 2

    static func question(_ id: Int) -> TripQuestion? {
        all.first { $0.id == id }
    }

    /// 現在等著問的題號。trips 是收下幾顆有出門的（紮營也算），lastTrip 是最後一顆收下的時刻。
    /// 第一題等第二趟回來，第一次休息留給湊東西。
    /// 之後要隔天（手機當地日期），而且上次回答之後又走過一趟。
    /// 答過的不會再問；手機時鐘往回調時「今天」沒有比較晚，就只是先不問。
    static func next(
        _ answers: [Int: TripAnswer],
        trips: Int,
        lastTrip: Millis?,
        now: Millis
    ) -> Int? {
        guard let lastTrip else { return nil }
        guard let ask = all.first(where: { answers[$0.id] == nil })?.id else { return nil }
        guard let before = answers.values.map(\.at).max() else {
            return trips >= TripRule.firstAskTrips ? ask : nil
        }
        let isLaterDay = Store.dayKey(now) > Store.dayKey(before)
        return isLaterDay && lastTrip > before ? ask : nil
    }

    /// 答案換成得到的東西，照回答的先後；同一刻的照題號。
    static func gains(_ answers: [Int: TripAnswer]) -> TripGains {
        var gains = TripGains()
        let order = answers.keys.sorted().stableSorted { answers[$0]?.at ?? 0 }
        for id in order {
            guard let pick = answers[id]?.pick else { continue }
            for perk in perks(id, pick: pick, answers) {
                add(perk, time: answers[id]?.at ?? 0, to: &gains)
            }
        }
        return gains
    }

    /// 這一題選這個會得到什麼，包括第一題剩下那樣。不認得的題號、選項回空的。
    static func perks(_ ask: Int, pick: Int, _ answers: [Int: TripAnswer]) -> [TripPerk] {
        guard let options = question(ask)?.options, options.indices.contains(pick) else {
            return []
        }
        guard ask == restAsk else { return options[pick] }
        let rest: TripKeep = answers[1]?.pick == 0 ? .jar : .blade
        return [.keep(rest)] + options[pick]
    }

    private static func add(_ perk: TripPerk, time: Millis, to gains: inout TripGains) {
        switch perk {
        case .folk:
            gains.folk += 1
        case let .keep(keep):
            gains.keeps.append(TripGot(item: .keep(keep), time: time))
        case let .hint(place):
            gains.hints.insert(place)
        case let .tale(ask):
            gains.tales.append(TripTale(ask: ask, time: time))
        }
    }
}
