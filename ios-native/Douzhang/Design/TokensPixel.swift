import SwiftUI

/// 像素介面（DD 甲「像素當家」）自己的顏色與尺寸：線跟一個像素一樣粗，面板是羊皮紙，操作落在土層。
/// 數字與色碼照設計稿的產生程式（.vibe/update-feel-1220/DD-介面重新規劃/gen.mjs 的 DAY、NIGHT 兩組）。
/// 稿子的線畫在盒子外面；這裡的元件把線算在自己的大小裡，所以「離邊多遠」是稿子的數字扣掉線。
/// 每色淺色、深色外觀各一個值。羊皮紙三階、主按鈕、選取框跟著主題換（下面的 PixelPalette）；
/// 線、字、土、金色、還沒輪到的字、紅字七套都一樣。
extension Tokens {
    enum Pixel {
        // MARK: 線與凸起

        /// 一個像素：面板、按鈕、物資條的線寬
        static let unit: CGFloat = 3
        /// 小東西的線：色塊、開關、清單裡的小圖框與小鈕、分隔線
        static let unitSmall: CGFloat = 2
        /// 按鈕下緣多的那一條：主按鈕與土層上的鈕、面板與半頁裡的鈕、清單一列裡的小鈕
        static let depthBig: CGFloat = 5
        static let depthMid: CGFloat = 4
        static let depthSmall: CGFloat = 3

        // MARK: 按鈕

        /// 線裡面那塊最少多高（三種大小同上，都夠手指按）；清單裡的小鈕多寬
        static let buttonBig: CGFloat = 56
        static let buttonMid: CGFloat = 46
        static let buttonSmall: CGFloat = 44
        static let buttonSmallWide: CGFloat = 60
        /// 字比系統的再粗一階，才壓得住 3 點的線；照舊跟著系統字級放大
        static let fontBig = Fonts.title3.weight(.heavy)
        static let fontMid = Fonts.chip.weight(.bold)

        // MARK: 開關、色塊、選取框

        /// 開關線裡面那塊多寬多高、裡面那顆多大、那顆離線多遠（線都是 unitSmall）
        static let toggleWide: CGFloat = 44
        static let toggleTall: CGFloat = 22
        static let toggleKnob: CGFloat = 16
        static let toggleInset: CGFloat = 3
        /// 色塊線裡面的邊長：一行字前面的、土層上標籤鈕裡的
        static let swatch: CGFloat = 10
        static let swatchBig: CGFloat = 18
        /// 選著的那一圈離框的線多遠（圈本身一個 unit 粗）
        static let pickGap: CGFloat = 3

        // MARK: 土層操作列、物資條

        /// 土層多高（含底部安全區 deckSafe：安全區由系統給，元件只撐上面那一段）
        static let deckTall: CGFloat = 144
        static let deckSafe: CGFloat = 34
        /// 最上面那條線到按鈕、左右離螢幕邊、鈕與鈕中間
        static let deckTop: CGFloat = 20
        static let deckSide: CGFloat = 16
        static let deckGap: CGFloat = 9
        /// 土層上的鈕線裡面多高（旁邊兩顆小的是正方形）
        static let deckButton: CGFloat = 60
        /// 物資條線裡面多高
        static let stockTall: CGFloat = 46

        // MARK: 點陣數字

        /// 一格幾點（照設計稿，字形二 6×9 格）：大時間 6 點（「25:00」寬 204、高 54）、
        /// 中的 3 點（「+25」「75／300」這種）、物資條與清單裡的份數 2 點
        static let digitBig: CGFloat = 6
        static let digitMid: CGFloat = 3
        static let digitSmall: CGFloat = 2
        /// 字與字中間空幾格（字形二是 2 格，三種大小都一樣）
        static let digitGap = 2

        // MARK: 顏色（七套主題都一樣）

        /// 線。深色外觀用淺褐：黑線在深色的紙上看不到
        static let lineTint = TintPair(0x2B2329, 0xA8946F)
        static let line = lineTint.color
        /// 字、次要的字
        static let inkTint = TintPair(0x2B2329, 0xF2E8DA)
        static let ink = inkTint.color
        static let inkSubTint = TintPair(0x4A4048, 0xC4B59C)
        static let inkSub = inkSubTint.color
        /// 土層、它上緣那一條亮線
        static let soilTint = TintPair(0x5B4032, 0x241A14)
        static let soil = soilTint.color
        static let soilHi = TintPair(0x7C5A44, 0x3A2A20).color
        /// 現在可以點的：金框、淡金底
        static let goldTint = TintPair(0xE0A82E, 0xF2C94C)
        static let gold = goldTint.color
        static let goldSoft = TintPair(0xFFF1C2, 0x3D3113).color
        /// 還沒輪到的：方塊裡的字、名字（按不下去的鈕也用後面這個）
        static let dimGlyph = TintPair(0x6E6352, 0x8F8473).color
        static let dimLabel = TintPair(0x5E5445, 0xA39884).color
        /// 只有「結束」與「清除所有資料」
        static let danger = TintPair(0xA8322B, 0xFF8A7E).color

        // MARK: 顏色（跟著主題換）

        /// 每次讀都去拿現在那套（ThemeState）：畫面在 body 裡讀到就會登記，換主題時自己重畫
        private static var now: PixelPalette {
            PixelPalette.find(ThemeState.shared.palette.id)
        }

        /// 羊皮紙中階：整頁底、半頁、物資條、土層上的小鈕
        static var parch: Color {
            now.parch.color
        }

        /// 亮階：頁面上的面板、清單裡的小圖框、第二顆按鈕
        static var parchHi: Color {
            now.parchHi.color
        }

        /// 暗階：分隔線、沒選中的分頁、按不下去的鈕、進度條的底
        static var parchLo: Color {
            now.parchLo.color
        }

        /// 主按鈕的底、上緣那條亮線、上面的字
        static var main: Color {
            now.main.color
        }

        static var mainHi: Color {
            now.mainHi.color
        }

        static var onMain: Color {
            now.onMain.color
        }

        /// 選著的那一個外面那圈
        static var pick: Color {
            now.pick.color
        }
    }
}

/// 跟著主題換的那幾個顏色（多米 12-24 選的 B）：羊皮紙三階、主按鈕、選取框。場景的天、地、像素圖不換。
struct PixelPalette: Equatable {
    let parch: TintPair
    let parchHi: TintPair
    let parchLo: TintPair
    let main: TintPair
    let mainHi: TintPair
    let onMain: TintPair
    let pick: TintPair

    /// 藕紫（預設、免費）。主按鈕與上面的字對到 ThemePalette.plum 的 accent、onAccent；選取框跟主按鈕同一個色
    static let plum = PixelPalette(
        parch: TintPair(0xF4E9CF, 0x2B241D),
        parchHi: TintPair(0xFBF4E2, 0x3A3128),
        parchLo: TintPair(0xE6D6AE, 0x1F1A15),
        main: TintPair(0x49334F, 0xCDB5D6),
        mainHi: TintPair(0x6A4E72, 0xE6D6EC),
        onMain: TintPair(0xFFFFFF, 0x2B1830),
        pick: TintPair(0x49334F, 0xCDB5D6)
    )

    /// 其他六套最後一片配（配好先給多米看比較頁再定），在那之前都回藕紫這一組。
    /// 七套都列出來：之後多一套主題這裡會編不過，才不會漏配。
    static func find(_ id: ThemeID) -> PixelPalette {
        switch id {
        case .plum, .hongdou, .qingci, .lanran, .shibing, .yuni, .shuimo: plum
        }
    }
}
