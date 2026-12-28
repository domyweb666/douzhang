import Foundation

/// 像素樣本頁上的字：只有開發版與 TestFlight 版看得到，給開發對樣子用，不進詞彙表、使用者看不到。
/// 物資的名字與「關閉」用現有的字（WordsTribe、Words），不在這裡重打。
enum WordsPixelSample {
    static let title = "像素樣本"
    static let dark = "深色"
    /// 開包的樣本頁（KK）：四個等級各按一次看整段
    static let sack = "開包"
    static let sackTag = "工作"

    // MARK: 框與面板

    static let frames = "框與面板"
    static let frame = "像素框"
    static let raised = "有凸起"
    static let thin = "細線"
    static let gold = "現在可以點的"
    static let picked = "選著的"
    static let panelRow = "面板裡的一列"
    static let panelNext = "再一列"

    // MARK: 按鈕

    static let buttons = "按鈕"
    static let keep = "收下這趟"
    static let learn = "學會蓋法（50 份）"
    static let move = "搬"
    static let remove = "拆"
    static let short = "還差 5 份"
    static let build = "蓋"
    static let tree = "看樹"
    static let resting = "沒按"
    static let pressed = "按著"

    // MARK: 開關、色塊、物資條

    static let smalls = "開關與色塊"
    static let toggle = "開關"
    static let stock = "物資條"
    /// 物資條上的份數（照設計稿待機那一張）
    static let stockGrain = "125"
    static let stockStone = "695"
    static let stockPigment = "370"
    static let stockWood = "45"
    static let stockHide = "10"

    // MARK: 點陣數字

    static let digits = "點陣數字"
    static let clock = "25:00"
    static let allDigits = "0123456789"
    static let marks = ":+/%"
    static let gain = "+25"
    static let share = "3/17"
    static let percent = "50%"

    // MARK: 土層操作列

    static let decks = "土層操作列"
    static let sound = "背景音"
    static let start = "開始"
    static let tag = "專注"
    static let jot = "記一筆"
    static let stop = "結束"

    // MARK: 小工具

    static let widgets = "小工具（照實際大小）"
    /// 專注中那幾張寫的「在做什麼」
    static let widgetDoing = "寫作"

    // MARK: 鎖定畫面的卡片

    static let live = "鎖定畫面的卡片（照實際大小）"
}
