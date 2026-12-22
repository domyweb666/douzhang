import Foundation

/// 一題提問：兩個選項，各得到什麼。題目與選項的字在 WordsTrip。
struct TripQuestion: Equatable, Sendable {
    var id: Int
    var options: [[TripPerk]]
}

/// 全部答案加起來得到的。
struct TripGains: Equatable {
    var folk = 0
    var keeps: [TripKeep] = []
    var hints: Set<TripPlace> = []
    var tales: [TripTale] = []
}

/// 村民來問的事：固定照順序，一次一題，沒有隨機。純函式。
enum TripAsk {
    static let all: [TripQuestion] = [
        TripQuestion(id: 1, options: [[.keep(.blade)], [.keep(.jar)]]),
        TripQuestion(id: 2, options: [[.folk], [.keep(.carving)]]),
        TripQuestion(id: 3, options: [[.folk], [.hint(.river)]]),
        TripQuestion(id: 4, options: [[.tale(4)], [.keep(.drum)]]),
        TripQuestion(id: 5, options: [[.keep(.bone)], [.tale(5)]]),
        TripQuestion(id: 6, options: [[.folk], [.hint(.forest)]]),
        TripQuestion(id: 7, options: [[.keep(.chick)], [.keep(.feather)]]),
        TripQuestion(id: 8, options: [[.hint(.mountain)], [.keep(.basket)]]),
        TripQuestion(id: 9, options: [[.tale(9)], [.keep(.headband)]]),
        TripQuestion(id: 10, options: [[.keep(.cane)], [.folk]]),
        TripQuestion(id: 11, options: [[.keep(.seat)], [.folk]]),
        TripQuestion(id: 12, options: [[.keep(.riverFlag)], [.keep(.mountainFlag)]]),
    ]

    static func question(_ id: Int) -> TripQuestion? {
        all.first { $0.id == id }
    }

    /// 現在等著問的題號。lastTrip 是最後一顆有出門的番茄收下的時刻。
    /// 第一題等第一趟回來；之後要隔天（手機當地日期），而且上次回答之後又走過一趟。
    /// 答過的不會再問；手機時鐘往回調時「今天」沒有比較晚，就只是先不問。
    static func next(_ answers: [Int: TripAnswer], lastTrip: Millis?, now: Millis) -> Int? {
        guard let lastTrip else { return nil }
        guard let ask = all.first(where: { answers[$0.id] == nil })?.id else { return nil }
        guard let before = answers.values.map(\.at).max() else { return ask }
        let isLaterDay = Store.dayKey(now) > Store.dayKey(before)
        return isLaterDay && lastTrip > before ? ask : nil
    }

    /// 答案換成得到的東西，照回答的先後；同一刻的照題號。
    static func gains(_ answers: [Int: TripAnswer]) -> TripGains {
        var gains = TripGains()
        let order = answers.keys.sorted().stableSorted { answers[$0]?.at ?? 0 }
        for id in order {
            for perk in perks(id, answers) {
                add(perk, time: answers[id]?.at ?? 0, to: &gains)
            }
        }
        return gains
    }

    private static func perks(_ id: Int, _ answers: [Int: TripAnswer]) -> [TripPerk] {
        guard let pick = answers[id]?.pick, let options = question(id)?.options,
              options.indices.contains(pick) else { return [] }
        return options[pick]
    }

    private static func add(_ perk: TripPerk, time: Millis, to gains: inout TripGains) {
        switch perk {
        case .folk:
            gains.folk += 1
        case let .keep(keep):
            gains.keeps.append(keep)
        case let .hint(place):
            gains.hints.insert(place)
        case let .tale(ask):
            gains.tales.append(TripTale(ask: ask, time: time))
        }
    }
}
