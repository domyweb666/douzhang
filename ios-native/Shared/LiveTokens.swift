import SwiftUI
import UIKit

/// 鎖定畫面與動態島的設計代號。擴充編不進 app 的 Tokens.swift（它連著整份資料型別），
/// 字級、間距直接用 Domy Design System（DomyTokens.swift 也編進擴充），跟 app 用的是同一組；
/// 標籤色由 app 從 Tokens.Tomato（跟著主題）抄進卡片（LiveCard.tint），這裡只把色碼變回顏色。
/// 這個檔 app 也編：樣本頁照實際大小畫同一張卡（Screens/PixelSampleLive）。
///
/// 顏色全部固定，不跟系統的深淺色換（12-27「夜裡的營火」）。原本底與字各是一個跟著深淺色換的顏色，
/// 可是系統解底色（activityBackgroundTint）與解卡片裡的字不是同一次：深色時底還是淺色那個、
/// 字已經換成深色的白，就成了白字壓米色底。固定之後兩邊怎麼解都一樣。
enum LiveTokens {
    // MARK: 顏色（固定）

    /// 卡片底：夜色
    static let night = color(0x1C1722)
    /// 字、次要的字
    static let ink = color(0xF2E8DA)
    static let inkSub = color(0xC4B59C)
    /// 色塊、進度條、開始鈕外面那圈線（跟 app 深色的 Tokens.Pixel.line 同一個）
    static let line = color(0xA8946F)
    /// 金：「到了」、進度條走過的、開始鈕；鈕上緣那條亮邊；金上面的字
    static let gold = color(0xF2C94C)
    static let goldLit = color(0xFFE28A)
    static let onGold = color(0x2B1830)
    /// 進度條還沒走的、地面上緣那條
    static let track = color(0x3D3149)
    /// 地面
    static let ground = color(0x2A2233)

    /// 營火與村民每個字的顏色：Tokens.TribeArt.palette 淺色那一組（深底上也看得出來），
    /// 兩邊要一起改（LiveLockTests 會查）。
    static let campInks: [Character: UInt32] = [
        "k": 0x2B2329,
        "w": 0xFFFFFF,
        "g": 0xB9B2A6,
        "G": 0x7F786E,
        "b": 0xB5824F,
        "B": 0x7A5231,
        "y": 0xE8C96A,
        "Y": 0xC39A3E,
        "l": 0x8CC25A,
        "L": 0x4E8B3A,
        "r": 0xE8542E,
        "o": 0xF29E38,
        "f": 0xFFD95A,
        "s": 0xF2C9A0,
        "S": 0xD9A87C,
        "n": 0x4A3A2C,
        "h": 0x6B4A32,
    ]

    static func color(_ hex: UInt32) -> Color {
        Color(uiColor: UIColor(domyHex: hex))
    }

    // MARK: 字

    /// 標籤名那一行、靈動島縮起來時右邊的字；後面那句細一點
    static let small = DomyTokens.TypeScale.footnote.font.weight(.bold)
    static let smallSoft = DomyTokens.TypeScale.footnote.font.weight(.medium)
    /// 動態島展開的倒數、到了、休息中的大字：數字等寬，倒數時不左右晃
    static let big = DomyTokens.TypeScale.largeTitle.font.monospacedDigit()
    /// 今天幾趟、一趟多長那一行
    static let row = DomyTokens.TypeScale.subheadline.font.monospacedDigit()
    static let button = DomyTokens.TypeScale.headline.font.weight(.heavy)
    /// 鎖定畫面：「到了」「休息中」、「再來一趟」、到了下面那一行
    static let head = DomyTokens.TypeScale.largeTitle.font.weight(.heavy)
    static let again = DomyTokens.TypeScale.title2.font.weight(.heavy)
    static let tail = DomyTokens.TypeScale.subheadline.font.weight(.bold)
    /// 鎖定畫面的倒數：點陣數字（Shared/PixelDigits.ttf，字形跟 app 的 PixelDigits 同一份，
    /// scripts/make_digit_font.py 做的）。一個字 9 格高，字級 45 就是一格 5 點；不跟系統字級放大。
    /// 滿一小時多兩個字，換小一號才不會頂到營火。真機上字型沒出來就把這兩個換回 big
    static let digitFont = "DouzhangPixelDigits"
    static let digits = Font.custom(digitFont, fixedSize: 45)
    static let digitsLong = Font.custom(digitFont, fixedSize: 33)
    static let buttonTracking: CGFloat = 4
    /// 鎖定畫面那張卡固定 150 點高（系統最多給 160）：三行字在「特大」剛好放得下，
    /// 再大「到了」那一態會超出去被切掉，所以字級放到這裡為止
    static let largestType = DynamicTypeSize.xxxLarge
    /// 字級開很大時寧可縮小，不要被切掉
    static let smallestScale = 0.6

    // MARK: 間距與尺寸

    static let pad = DomyTokens.Space.s4
    static let gap = DomyTokens.Space.s2
    static let tight = DomyTokens.Space.s1
    static let pillWide = DomyTokens.Space.s5
    static let pillTall = DomyTokens.Space.s2
    /// 標籤的色塊線裡面的邊長：標籤名前面、今天幾趟前面（跟 app 的 Tokens.Pixel.swatch 同一個數）
    static let swatchSmall: CGFloat = 10
    /// 靈動島縮起來時左邊、最小那顆圓裡的：連線剛好 18
    static let swatchCompact: CGFloat = 14
    /// 色塊外面那圈線多粗（跟 app 的 Tokens.Pixel.unitSmall 同一個數）
    static let swatchEdge: CGFloat = 2

    // MARK: 鎖定畫面那張卡（照設計稿 JJ 的 mkLockA，稿子 358×150）

    static let cardTall: CGFloat = 150
    /// 左邊那一欄離左邊、離上面；有開始鈕那一態靠上一點
    static let lockLead: CGFloat = 20
    static let lockTop: CGFloat = 18
    static let lockTopTight: CGFloat = 12
    /// 那一欄每一行中間：有倒數與進度條的寬一點
    static let lockGap: CGFloat = 10
    static let lockGapTight: CGFloat = 6
    /// 色塊與標籤名、標籤名與後面那句中間
    static let tagGap: CGFloat = 7
    /// 進度條多寬、多高
    static let barWide: CGFloat = 150
    static let barTall: CGFloat = 8
    /// 系統的直條 4 點高：拉高幾倍；兩頭圓的各多出去幾點切掉
    static let barStretch: CGFloat = 2
    static let barOver: CGFloat = 4
    /// 開始鈕：金色那一塊多大、外框多粗、下緣多厚、上緣亮邊多粗
    static let startWide: CGFloat = 104
    static let startTall: CGFloat = 44
    static let startEdge: CGFloat = 3
    static let startDepth: CGFloat = 3
    /// 地面多高、上緣那條多粗
    static let groundTall: CGFloat = 24
    static let groundEdge: CGFloat = 3
    /// 營火那一組：離右邊、腳離卡片底邊（腳踩進地面 7 點）、三樣中間、離左邊那一欄至少多遠
    static let campTrail: CGFloat = 22
    static let campFoot: CGFloat = 17
    static let campGap: CGFloat = 6
    static let campRoom: CGFloat = 8
    /// 村民、營火一格幾點
    static let folkCell: CGFloat = 4
    static let fireCell: CGFloat = 5
    /// 到了那一態火上面飄的三點火星：多大，各離營火左上角多遠
    static let sparkSide: CGFloat = 5
    static let sparks = [
        CGSize(width: 24, height: -34),
        CGSize(width: 48, height: -48),
        CGSize(width: 10, height: -16),
    ]
}
