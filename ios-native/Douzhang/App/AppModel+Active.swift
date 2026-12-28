import Foundation

/// 回到 app 的那一刻要對齊的事，與通知權限。
extension AppModel {
    /// 回到前景：時鐘立刻重算（鎖屏放過到點回來不閃計時中）；權限可能剛從系統設定改回來。
    func becameActive() {
        tick()
        notifier.clearDelivered()
        refreshNotif()
        cloud.becameActive()
        Task { await calendar.look() }
        // 鎖定畫面的卡片：接回殺掉前那張、收掉待機太久的。還沒讀完檔不對（空狀態會把計時中那張收掉）
        if loaded {
            live.sync(state, now: TimeText.nowMillis(), force: true)
            widgets.sync(state, now: TimeText.nowMillis(), force: true)
            syncWrist()
        }
    }

    /// 權限從沒允許翻成允許時，要重排一次通知。
    func refreshNotif() {
        Task {
            let status = await notifier.status()
            notif = status
            let isOff = status != .granted
            if !isOff, notifWasOff {
                notifier.sync(state, now: TimeText.nowMillis(), force: true)
            }
            notifWasOff = isOff
        }
    }
}
