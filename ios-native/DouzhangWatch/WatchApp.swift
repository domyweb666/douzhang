import SwiftUI

/// Apple Watch 計時（完整版）。錶是手機的遙控器加一個照結束時刻倒數的鐘：
/// 不存紀錄、不自己改狀態，按了什麼都送去手機做（WristPhone）。
@main
struct DouzhangWatchApp: App {
    @State private var phone = WristPhone.main

    init() {
        WristPhone.main.start()
    }

    var body: some Scene {
        WindowGroup {
            WatchRoot()
                .environment(phone)
        }
    }
}
