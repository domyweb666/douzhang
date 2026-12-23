import Accessibility
import Foundation
import Observation

/// 出門這件事開著哪一張半頁。共用一個 sheet（TripPanelHost），不會互相擋。
enum TripPanel: Identifiable, Hashable {
    /// 村民來問的第幾題
    case ask(Int)
    /// 他們的東西，也在那裡湊
    case things

    var id: Self {
        self
    }
}

/// 出門那一份算好的內容，掛在 TribeDesk 底下（TribeDesk.trip），跟部落的 snapshot 同一個時機算。
/// 要掃整份紀錄：只在紀錄、地塊、出門紀錄、選的那格變了，或換了一天時算，不在每次重畫時算。
@MainActor
@Observable
final class TripDesk {
    private(set) var shot: TripSnapshot?
    /// 現在開著哪一張半頁
    var panel: TripPanel?
    /// 開著整張地圖
    var inWhole = false
    /// 剛點的那一格講了什麼（走過的、過不去的）；nil 就是平常那行狀態
    private(set) var note: String?
    /// 上次算的時候是哪一天。提問要隔天才問，換了一天就要重算
    @ObservationIgnored private var dayKey = ""

    func refresh(_ state: AppState, book: TripBook, plots: [Int: TribePlot], now: Millis) {
        dayKey = Store.dayKey(now)
        let next = Trip.snapshot(
            state,
            sheet: book.sheet,
            plots: plots,
            draft: book.draft,
            target: book.target,
            now: now
        )
        if next != shot {
            shot = next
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

    /// 點了地圖上的一格：走過的、過不去的只講一句；霧裡的設成目標，再點一次取消。
    func touch(_ spot: LandSpot, book: TripBook) {
        guard let shot else { return }
        if spot == .home {
            say(WordsLand.home)
        } else if let stop = shot.open[spot] {
            say(WordsLand.told(stop))
        } else if shot.map.tiles[spot] == nil {
            say(WordsLand.cloud)
        } else {
            note = nil
            book.aim(book.target == spot ? nil : spot)
        }
    }

    func hush() {
        if note != nil {
            note = nil
        }
    }

    func closeAll() {
        if panel != nil {
            panel = nil
        }
        if inWhole {
            inWhole = false
        }
        hush()
    }

    private func say(_ text: String) {
        note = text
        AccessibilityNotification.Announcement(text).post()
    }
}
