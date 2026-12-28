import EventKit
import Foundation
import os

/// 真的系統行事曆。只要「只加入」的權限：看不到使用者的行程，也改不了、刪不掉寫進去的。
/// 是 actor：存一筆要跟系統來回，放主執行緒會卡到收下那一刻的動畫。
actor SystemCalendar: CalendarDoor {
    private static let log = Logger(subsystem: "org.domyweb.douzhang", category: "calendar")
    private var opened: EKEventStore?

    /// 用到才開：沒打開這個功能的人不碰系統行事曆
    private var store: EKEventStore {
        if let opened {
            return opened
        }
        let made = EKEventStore()
        opened = made
        return made
    }

    func access() -> CalendarAccess {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .notDetermined: .undetermined
        case .writeOnly, .fullAccess: .granted
        default: .denied
        }
    }

    func ask() async -> Bool {
        do {
            return try await store.requestWriteOnlyAccessToEvents()
        } catch {
            note("ask", error)
            return false
        }
    }

    func write(_ entry: CalendarEntry) async -> CalendarProblem? {
        guard access() == .granted else { return .noAccess }
        // 收下完馬上鎖屏也寫得完
        let grace = await BackgroundGrace()
        let found = save(entry)
        await grace.end()
        return found
    }

    private func save(_ entry: CalendarEntry) -> CalendarProblem? {
        guard let calendar = store.defaultCalendarForNewEvents else { return .failed }
        let event = EKEvent(eventStore: store)
        event.calendar = calendar
        event.title = entry.title
        event.startDate = Store.date(entry.start)
        event.endDate = Store.date(entry.end)
        event.timeZone = entry.zone.flatMap { TimeZone(identifier: $0) }
        // 已經做完的事，不要提醒
        event.alarms = []
        do {
            try store.save(event, span: .thisEvent, commit: true)
            return nil
        } catch {
            note("save", error)
            return .failed
        }
    }

    /// 只印哪一步與錯誤的型別，不印在做什麼。
    private func note(_ what: String, _ error: Error) {
        let kind = String(describing: type(of: error))
        SystemCalendar.log.error("\(what, privacy: .public): \(kind, privacy: .public)")
    }
}

extension CalendarLink {
    /// app 用的那一個
    static var standard: CalendarLink {
        CalendarLink(door: SystemCalendar())
    }
}
