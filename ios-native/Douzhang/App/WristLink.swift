import Foundation
import os
import WatchConnectivity

/// 跟 Apple Watch 的連線，手機這一頭。傳什麼、做不做由 WristPlan、WristDesk 算；這裡只管收與送。
/// 沒配對錶、錶上沒裝這個 app：什麼都不送、什麼都不顯示。任何失敗都只是錶上沒更新，計時照常。
@MainActor
final class WristLink {
    private static let log = Logger(subsystem: "org.domyweb.douzhang", category: "wrist")

    /// 記得最近做過的幾下就夠：超過 WristLimit.waitMs 的本來就不做
    private static let doneKept = 20

    /// 在背景問到的「買了沒」：那時沒有畫面，AppModel.fullStatus 還沒有人告訴它
    var known = FullStatus.unknown
    private(set) var done: [String] = []

    private var ear: WristEar?
    private var isListening = false
    private var lastCard: WristCard?
    private var queue: Task<Void, Never>?

    /// 接上系統。onReady：錶剛接上、剛裝好、剛換一支，要把現在的狀態整份送一次。
    func start(
        onReady: @escaping @MainActor () -> Void,
        onWish: @escaping @MainActor (WristWish) async -> WristAnswer
    ) {
        guard ear == nil, WCSession.isSupported() else { return }
        let ear = WristEar()
        ear.onChange = { [weak self] in
            self?.look(onReady: onReady)
        }
        ear.onWish = { [weak self] parcel, reply in
            self?.hear(parcel, reply: reply, onWish: onWish)
        }
        self.ear = ear
        WCSession.default.delegate = ear
        WCSession.default.activate()
    }

    /// 錶在不在、裝了沒變了。
    private func look(onReady: () -> Void) {
        let session = WCSession.default
        let isHere = session.activationState == .activated
            && session.isPaired && session.isWatchAppInstalled
        isListening = isHere
        // 錶可能換了一支、重裝過，手上那份不算數
        lastCard = nil
        if isHere {
            onReady()
        }
    }

    /// 一件一件照到的順序做：前一下還在等讀檔，後一下就先排著，不會插隊、不會同時做。
    private func hear(
        _ parcel: [String: Any],
        reply: WristReply,
        onWish: @escaping @MainActor (WristWish) async -> WristAnswer
    ) {
        let wish = WristWire.open(WristWish.self, from: parcel, key: WristWire.wish)
        let previous = queue
        queue = Task {
            await previous?.value
            guard let wish else {
                // 看不懂：錶上的版本比手機新
                reply.send(WristAnswer(refusal: .trouble, note: nil))
                return
            }
            await reply.send(onWish(wish))
        }
    }

    func remember(_ id: String) {
        done = Array((done + [id]).suffix(Self.doneKept))
    }

    var isIdle: Bool {
        !isListening
    }

    /// 狀態變了就送；內容沒變不送。背景傳的那份系統只留最新的，錶下次打開讀得到；
    /// 錶的 app 正開著就再直接送一次，才不用等。
    func send(_ card: WristCard, force: Bool) {
        guard isListening, force || card != lastCard else { return }
        let note = WristNote(card: card, madeAt: TimeText.nowMillis())
        let parcel = WristWire.pack(note, as: WristWire.note)
        let session = WCSession.default
        do {
            try session.updateApplicationContext(parcel)
            lastCard = card
        } catch {
            lastCard = nil
            Self.note(error)
        }
        if session.isReachable {
            session.sendMessage(parcel, replyHandler: nil) { Self.note($0) }
        }
    }

    /// 只記哪一種錯：那一包裡有標籤名，不准進 log
    private nonisolated static func note(_ error: Error) {
        let code = (error as NSError).code
        log.error("wrist not sent: \(code, privacy: .public)")
    }
}

/// 回信。系統給的那個函式在哪條執行緒叫都可以，只叫一次。
struct WristReply: @unchecked Sendable {
    let handler: ([String: Any]) -> Void

    func send(_ answer: WristAnswer) {
        handler(WristWire.pack(answer, as: WristWire.answer))
    }
}

/// 系統在背景執行緒叫的那幾個，照順序轉回主執行緒。
final class WristEar: NSObject, WCSessionDelegate, @unchecked Sendable {
    /// 兩個都只在主執行緒寫、讀；在 activate 之前就填好
    @MainActor var onChange: () -> Void = {}
    @MainActor var onWish: ([String: Any], WristReply) -> Void = { _, _ in }

    private func changed() {
        DispatchQueue.main.async {
            MainActor.assumeIsolated { self.onChange() }
        }
    }

    func session(
        _: WCSession,
        activationDidCompleteWith _: WCSessionActivationState,
        error _: Error?
    ) {
        changed()
    }

    func sessionWatchStateDidChange(_: WCSession) {
        changed()
    }

    func sessionDidBecomeInactive(_: WCSession) {
        changed()
    }

    /// 換了一支錶：要自己再接一次。
    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    func session(
        _: WCSession,
        didReceiveMessage message: [String: Any],
        replyHandler: @escaping ([String: Any]) -> Void
    ) {
        let reply = WristReply(handler: replyHandler)
        DispatchQueue.main.async {
            MainActor.assumeIsolated { self.onWish(message, reply) }
        }
    }
}
