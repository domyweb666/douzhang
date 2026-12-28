import UserNotifications

/// 到點的通知只有 iPhone 排的那一則：iPhone 鎖著、螢幕暗著時系統自己轉到錶上、震一下，錶不另外排。
/// 錶的 app 正開著時系統會先來問這裡：畫面上已經自己震過就不再響，不然一次到點會震兩下。
final class WatchNotices: NSObject, UNUserNotificationCenterDelegate {
    func attach() {
        UNUserNotificationCenter.current().delegate = self
    }

    func userNotificationCenter(
        _: UNUserNotificationCenter,
        willPresent _: UNNotification
    ) async -> UNNotificationPresentationOptions {
        // 畫面本身就是到點那一頁，不用再蓋一張
        await WristPhone.main.hearsNotice() ? [.sound] : []
    }
}
