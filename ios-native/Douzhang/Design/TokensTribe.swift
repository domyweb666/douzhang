import CoreGraphics

/// 部落（遊戲層「神之意志」）畫面自己的尺寸。顏色、字級、間距、圓角照舊用 Tokens 其他代號；
/// 像素圖的色盤、格數、走動與崇拜的數字在 TokensTribeArt.swift。
extension Tokens {
    enum TribePage {
        /// 半頁選單與休息畫面那張卡上的小圖多大：16 格的圖，三倍螢幕上一格剛好 9 個像素
        static let icon: CGFloat = 48
        /// 半頁「蓋到一半」「蓋好的」那張大圖，小圖的兩倍
        static let iconLarge = icon * 2
        /// 進度條多粗
        static let bar: CGFloat = 8
        /// 收下不到這麼久（毫秒）才講「進倉庫了」、才演休息卡的小圖；從別頁回來不重演
        static let gainWindowMs = 3000.0
        /// 「發生過的事」左邊日期那一欄多寬（跟著字級放大）
        static let dateColumn: CGFloat = 68
        /// 開始鈕那塊（含物資列）的下緣到地平線
        static let skyGap = Tokens.Layout.group
        /// 物資膠囊前面那個標籤色的小方塊：多大、圓角
        static let chipDot: CGFloat = 9
        static let chipDotRadius: CGFloat = 2
        /// 物資列最多幾個、一排幾個
        static let chipMax = 6
        static let chipPerRow = 3
        /// 輔助使用的大字級一排幾個；還是放不下時字最多縮到幾倍
        static let chipPerRowBig = 2
        static let chipShrink: CGFloat = 0.5
        /// 數字跳一下：放大到幾倍、停多久（秒）再縮回去
        static let chipBump: CGFloat = 1.25
        static let chipBumpHold = 0.18
        /// 最上面那句話留多久（秒）
        static let toastSeconds = 2.0
        /// 花完物資那句比較長，多留一會
        static let toastLong = 4.0
        /// 首頁最上面那句話與選地那一條往下放多少：讓開左右上角那一排膠囊
        static let toastDrop = Tokens.Space.m + Tokens.Shape.tapMin + Tokens.Space.s
        /// 拜的訊號留多久（秒）就收掉，比拜完久：之後才出現的場景不會把舊的那一次再演一遍
        static let worshipKeep = 5.0
        /// 整頁部落：畫面太矮時，地平線最高到整頁高的幾成（上面要放關閉鈕與物資列）
        static let coverSky: CGFloat = 0.3
        /// 計時中的天色：幾秒算一次進度、整段分成幾階（階數沒變場景就不重畫）
        static let dawnBeat = 20.0
        static let dawnSteps = 60.0
        /// 待機與休息時場景自己重算一次的間隔（秒）：一天。跟計時中包在同一個 TimelineView 裡，
        /// 換態才不會重建；內容變了照樣馬上重畫，不等這個
        static let restBeat = 86400.0
        /// 計時中地面佔那一頁的幾成：比待機矮，地平線才會在環下面那行時間的下面，時間不會壓在房子上
        static let dawnShare: CGFloat = 0.28
    }
}
