import Foundation
import Observation

/// 系統行事曆那一頭。真的在 SystemCalendar，測試換成假的。
protocol CalendarDoor: Sendable {
    func access() async -> CalendarAccess
    /// 要「只加入」的權限。問過的不會再跳框，直接回答案
    func ask() async -> Bool
    /// 寫一筆。寫成回 nil
    func write(_ entry: CalendarEntry) async -> CalendarProblem?
}

/// 「寫進行事曆」（完整版）：開關、寫過哪幾趟、寫不進去的那一句。要不要寫由 CalendarRule 決定。
/// 開關與寫過的編號只在這支手機的 UserDefaults，不進備份檔、不同步。
/// 只有寫入的權限讀不回來，所以靠寫過的編號擋重複；寫不成都不往外丟，不能擋著收下。
@MainActor
@Observable
final class CalendarLink {
    static let switchKey = "calendar.isOn"
    static let writtenKey = "calendar.written"

    private(set) var isOn: Bool
    private(set) var problem: CalendarProblem?

    @ObservationIgnored private let door: CalendarDoor
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var status = FullStatus.unknown
    @ObservationIgnored private var waiting: [CalendarEntry] = []
    /// 最後交出去的那一筆：一筆一筆照順序寫，測試也等它
    @ObservationIgnored private(set) var sending: Task<Void, Never>?

    init(door: CalendarDoor, defaults: UserDefaults = .standard) {
        self.door = door
        self.defaults = defaults
        isOn = defaults.bool(forKey: Self.switchKey)
    }

    private var written: [String] {
        get { defaults.stringArray(forKey: Self.writtenKey) ?? [] }
        set { defaults.set(newValue, forKey: Self.writtenKey) }
    }

    private var isPaid: Bool {
        FullRule.allows(.calendar, status: status)
    }

    /// 開關。要打開才問權限；不允許就不開，下面那一句講怎麼打開。
    func turn(_ next: Bool) async {
        guard next else {
            waiting = []
            problem = nil
            save(false)
            return
        }
        guard isPaid else { return }
        let isAllowed = await door.ask()
        guard isPaid else { return }
        problem = isAllowed ? nil : .noAccess
        if isAllowed {
            save(true)
        }
    }

    private func save(_ next: Bool) {
        isOn = next
        defaults.set(next, forKey: Self.switchKey)
    }

    /// 買了沒變了。退款只停寫，開關留著；知道買了就把先拿著的寫進去。
    func setStatus(_ next: FullStatus) {
        status = next
        let held = waiting
        waiting = []
        guard next != .notOwned else {
            problem = nil
            return
        }
        held.forEach(kept)
        Task { await look() }
    }

    /// 剛在這支手機收下的一趟。
    func kept(_ entry: CalendarEntry) {
        switch CalendarRule.move(entry.id, isOn: isOn, status: status, written: written) {
        case .skip:
            break
        case .hold:
            waiting.append(entry)
        case .write:
            send(entry)
        }
    }

    /// 先記編號再寫：寫到一半 app 被收掉，寧可少一筆也不要兩筆。沒寫成的拿掉編號。
    private func send(_ entry: CalendarEntry) {
        written.append(entry.id)
        let last = sending
        sending = Task {
            await last?.value
            let found = await door.write(entry)
            if found != nil {
                written.removeAll { $0 == entry.id }
            }
            // 寫的途中關掉了：那一句不用再講
            problem = isOn ? found : nil
        }
    }

    /// 看一眼權限還在不在：回到前景、打開設定頁、知道買了的時候。
    func look() async {
        guard isOn, isPaid else { return }
        let found = await door.access()
        guard isOn, isPaid else { return }
        if found != .granted {
            problem = .noAccess
        } else if problem == .noAccess {
            problem = nil
        }
    }

    /// 點了寫不進去的那一句。回要不要帶去系統設定：
    /// 還沒問過的（換機還原）系統設定裡沒有這一項，直接問就好。
    func needsSettings() async -> Bool {
        guard await door.access() == .undetermined else { return true }
        await turn(true)
        return false
    }

    /// 清除所有資料：開關關掉，寫過的編號也忘掉。系統行事曆裡的拿不回來。
    func reset() {
        waiting = []
        problem = nil
        isOn = false
        defaults.removeObject(forKey: Self.switchKey)
        defaults.removeObject(forKey: Self.writtenKey)
    }
}
