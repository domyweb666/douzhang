import Observation

/// 原本是左右滑的三頁停在哪一頁。三頁在介面以玩法重排 GG1 拿掉了：現在只剩一個殼，沒有人建立、沒有人注入。
/// HomeTribeBack、HomeTribeDawn、HomeLand、LandStrip 四個檔是選填讀它，讀不到就照 model.page 判斷；
/// 那四個檔這一輪不動，所以型別先留著，地圖那幾個檔刪的時候一起收（GG 規格代決 2）。
/// 行囊推進哪一頁（pushed、supportOpen）搬到 PackRoute。
@MainActor
@Observable
final class PagerMotion {
    private(set) var rest: Page? = .home
}
