import Foundation
import Observation

/// 出門探險開著哪一張半頁。三種共用一個 sheet（TripPanelHost），不會互相擋。
enum TripPanel: Identifiable, Hashable {
    /// 這趟去哪裡
    case plan
    /// 村民來問的第幾題
    case ask(Int)
    /// 擺出來的一樣東西
    case item(TripItem)

    var id: Self {
        self
    }
}

/// 出門那一份算好的內容，掛在 TribeDesk 底下（TribeDesk.trip），跟部落的 snapshot 同一個時機算。
/// 要掃整份紀錄：只在紀錄、地塊、出門紀錄、選的地方變了，或換了一天時算，不在每次重畫時算。
@MainActor
@Observable
final class TripDesk {
    private(set) var shot: TripSnapshot?
    /// 場景要畫的那一排（Trip.shown）：對不到番茄的已經拿掉
    private(set) var shelf: [TripItem] = []
    /// 現在開著哪一張半頁
    var panel: TripPanel?
    /// 上次算的時候是哪一天。提問要隔天才問，換了一天就要重算
    @ObservationIgnored private var dayKey = ""

    func refresh(_ state: AppState, book: TripBook, plots: [Int: TribePlot], now: Millis) {
        dayKey = Store.dayKey(now)
        let next = Trip.snapshot(
            state,
            sheet: book.sheet,
            plots: plots,
            chosen: book.chosen,
            now: now
        )
        if next != shot {
            shot = next
        }
        let items = Trip.shown(book.sheet.shelf, in: next)
        if items != shelf {
            shelf = items
        }
    }

    /// 上次算完之後換了一天。
    func isStale(now: Millis) -> Bool {
        shot != nil && dayKey != Store.dayKey(now)
    }

    /// 剛收下的這顆有出門：最上面那句改講帶了什麼回來。沒出門回 nil，照原本講物資。
    func welcome(_ gain: TribeGain) -> String? {
        guard let last = shot?.last, last.key == gain.key, let end = last.end else { return nil }
        return WordsTrip.welcome(end, era: gain.era)
    }

    // MARK: 擺出來

    func isShown(_ item: TripItem) -> Bool {
        shelf.contains(item)
    }

    /// 擺滿了。只算畫得出來的，跟場景同一排。
    var isFull: Bool {
        shelf.count >= TripRule.shelfMax
    }

    /// 擺進部落。把現在畫得出來的那排一起傳過去：匯入換掉番茄之後，舊的東西才不會一直佔著位子。
    func put(_ item: TripItem, book: TripBook, now: Millis) {
        guard let shot else { return }
        book.show(item, now: now, shown: Trip.shown(book.sheet.shelf, in: shot))
    }

    func closeAll() {
        if panel != nil {
            panel = nil
        }
    }
}
