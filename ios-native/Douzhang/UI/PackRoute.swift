import Observation

/// 設定（叫過「行囊」）現在推進哪一頁。原本放在 PagerMotion（左右滑三頁時用來鎖住換頁），
/// 介面以玩法重排 GG1 拿掉三頁之後搬來這裡。RootView 的那一層拿著、傳下來：
/// 行囊的 NavigationStack 照它推頁，最外面的鍵盤那一行看 supportOpen。
@MainActor
@Observable
final class PackRoute {
    /// 推進專注節奏那一頁了
    var pushed = false
    /// 推進「支援對話」了：鍵盤出來時由 KeyboardRoom 自己抬，外面那一層不理鍵盤
    var supportOpen = false
    /// 點了還沒買的那一列：購買那一區看到就開付費頁（SettingsPurchase），開了就收回
    var fullAsked = false
    /// 推進「使用說明」「新功能」了
    var guideOpen = false
    var newsOpen = false

    /// 換到別的地方了（回地面、換到倉庫或日記、開始計時被拉回地面）：行囊退回第一層，
    /// 下次進來不會還停在推進去的那頁。
    func moved(to page: Page) {
        guard page != .pack else { return }
        if pushed {
            pushed = false
        }
        if supportOpen {
            supportOpen = false
        }
        if guideOpen {
            guideOpen = false
        }
        if newsOpen {
            newsOpen = false
        }
    }
}
