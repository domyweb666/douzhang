import Foundation
import Observation
import WatchConnectivity
import WatchKit

/// 錶這一頭：收手機傳來的狀態、把想做的事送去手機、到點震一下。
/// 狀態只有手機最後傳來的那一份；系統會留著（receivedApplicationContext），錶不另外存。
@MainActor
@Observable
final class WristPhone {
    static let main = WristPhone()

    private(set) var note: WristNote?
    /// 現在送得到手機。送不到時按鈕按不下去
    private(set) var isNear = false
    /// 等了一下還是接不上，才在畫面上說
    private(set) var isFar = false
    /// 送出去還沒有回音的那一件：這時不能再按
    private(set) var doing: WristWish.Move?
    /// 上一下沒做成的原因
    private(set) var problem: String?
    /// 在錶上選的標籤。只留在錶上，不改手機主畫面選著的那個
    var pickedId: String?

    @ObservationIgnored private var buzz = WristBuzz()
    @ObservationIgnored private var waitingId: String?
    @ObservationIgnored private var farWait: Task<Void, Never>?
    @ObservationIgnored private let ear = WristPhoneEar()
    @ObservationIgnored private let notices = WatchNotices()

    var card: WristCard? {
        note?.card
    }

    /// 開始鈕會開的那個標籤：在錶上選過、還在的，不然照手機。
    var tag: WristTag? {
        card?.tags.first { $0.id == pickedId } ?? card?.tag
    }

    static func now() -> Millis {
        Date().timeIntervalSince1970 * WristLimit.msPerSecond
    }

    func start() {
        #if DEBUG
            if let shot = WatchShot.current {
                note = shot.note(now: Self.now())
                isNear = shot != .far
                isFar = shot == .far
                return
            }
        #endif
        notices.attach()
        ear.attach()
    }

    // MARK: 手機傳來的

    func take(_ next: WristNote) {
        let kept = WristSync.newer(note, next, now: Self.now())
        if kept.card != card {
            problem = nil
        }
        note = kept
    }

    /// 連得上、連不上變了；剛接上就問一次最新的。
    func reach(_ isReachable: Bool) {
        isNear = isReachable
        farWait?.cancel()
        if isReachable {
            isFar = false
            look()
            return
        }
        farWait = Task { [weak self] in
            try? await Task.sleep(for: .seconds(WatchTokens.farAfter))
            if !Task.isCancelled {
                self?.isFar = true
            }
        }
    }

    // MARK: 送去手機

    /// 打開、抬起手腕時問一次。沒回音不說什麼：畫面照手上那份走。
    func look() {
        guard isNear, doing == nil else { return }
        send(WristWish(id: UUID().uuidString, move: .look, pressedAt: Self.now(), seen: ""))
    }

    /// 按了一下。face 是按下時看到的那一面。沒回音之前不准再按，也不先假裝做好了。
    func press(_ move: WristWish.Move, on face: WristFace, tagId: String? = nil) {
        guard isNear, doing == nil else { return }
        let id = UUID().uuidString
        doing = move
        waitingId = id
        problem = nil
        WKInterfaceDevice.current().play(.click)
        send(WristWish(id: id, move: move, pressedAt: Self.now(), seen: face.mark, tagId: tagId))
        Task {
            try? await Task.sleep(for: .seconds(WristLimit.waitMs / WristLimit.msPerSecond))
            settle(id, refusal: WristWords.silent)
        }
    }

    private func send(_ wish: WristWish) {
        ear.send(wish) { [weak self] answer in
            guard let self else { return }
            if let note = answer?.note {
                take(note)
            }
            if let answer {
                settle(wish.id, refusal: answer.refusal.map(WristWords.refused))
            } else {
                settle(wish.id, refusal: WristWords.silent)
            }
        }
    }

    /// 這一下有結果了。晚到的回信（已經說過沒回應）只換狀態，不再說一次。
    private func settle(_ id: String, refusal: String?) {
        guard waitingId == id else { return }
        waitingId = nil
        problem = refusal
        let done: WKHapticType = doing == .start ? .start : .success
        doing = nil
        WKInterfaceDevice.current().play(refusal == nil ? done : .failure)
    }

    // MARK: 到點

    /// 下一個到點還有幾秒。沒有是 nil。
    func untilEnd() -> Double? {
        guard let card, card.hasFull, card.stage != .idle else { return nil }
        let now = Self.now()
        let ends = [card.span?.endAt, card.next?.endAt].compactMap { $0 }
        return ends.filter { $0 > now }.min().map { ($0 - now) / WristLimit.msPerSecond }
    }

    /// app 開在眼前時自己數到了。
    func arrived() {
        if buzz.take(card, at: Self.now()) {
            WKInterfaceDevice.current().play(.notification)
        }
    }

    /// 手機的通知轉過來時，這個到點震過了沒。沒震過才讓系統響。
    func hearsNotice() -> Bool {
        buzz.hear(card, at: Self.now() + WristLimit.earlyMs)
    }
}

/// 系統在背景執行緒叫的那幾個，照順序轉回主執行緒。
final class WristPhoneEar: NSObject, WCSessionDelegate, @unchecked Sendable {
    func attach() {
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// 送一件事。回信、送不出去（nil）都在主執行緒回來。
    func send(_ wish: WristWish, then finish: @escaping @MainActor (WristAnswer?) -> Void) {
        let parcel = WristWire.pack(wish, as: WristWire.wish)
        WCSession.default.sendMessage(parcel, replyHandler: { reply in
            let answer = WristWire.open(WristAnswer.self, from: reply, key: WristWire.answer)
            Self.onMain { finish(answer) }
        }, errorHandler: { _ in
            // 送不出去跟沒回應是同一句話，原因對使用者沒有用
            Self.onMain { finish(nil) }
        })
    }

    private static func onMain(_ work: @escaping @MainActor () -> Void) {
        DispatchQueue.main.async {
            MainActor.assumeIsolated(work)
        }
    }

    private func take(_ parcel: [String: Any]) {
        guard let note = WristWire.open(WristNote.self, from: parcel, key: WristWire.note)
        else { return }
        Self.onMain { WristPhone.main.take(note) }
    }

    func session(
        _ session: WCSession,
        activationDidCompleteWith _: WCSessionActivationState,
        error _: Error?
    ) {
        // 上次手機傳來的那一份系統留著：手機不在旁邊時從這裡接著倒數
        take(session.receivedApplicationContext)
        sessionReachabilityDidChange(session)
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        let isReachable = session.isReachable
        Self.onMain { WristPhone.main.reach(isReachable) }
    }

    func session(_: WCSession, didReceiveApplicationContext context: [String: Any]) {
        take(context)
    }

    func session(_: WCSession, didReceiveMessage message: [String: Any]) {
        take(message)
    }
}
