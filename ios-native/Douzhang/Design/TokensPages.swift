import SwiftUI

/// 單獨一頁的尺寸（Tokens.swift 快滿 300 行，另外放）：長度的刻度尺、主畫面、筆記本、聚焦模式、完整版、鈴響頁、分析的圓餅。
extension Tokens {
    /// 刻度尺：一分鐘一格，線從下往上長，數字在線上面。
    enum Dial {
        static let slot: CGFloat = 12
        static let label: CGFloat = 20
        static let tickShort: CGFloat = 16
        static let tickLong: CGFloat = 28
        static let tickOn: CGFloat = 40
        static let tickWidth: CGFloat = 2
        static let tickWidthOn: CGFloat = 4
        static let height = label + Layout.item + tickOn
        static let pointerWidth: CGFloat = 16
        static let pointerHeight: CGFloat = 10
        static let doneWidth = DomyTokens.Size.heroButton
    }

    /// 主畫面待機與計時中：開始鈕、圓鈕。
    enum Home {
        static let start = DomyTokens.Size.heroButton
        static let round = DomyTokens.Size.button
        /// 標籤圓鈕裡那顆番茄；計時中那排圓鈕一欄多寬
        static let roundTomato: CGFloat = 34
        static let roundColumn: CGFloat = 80
        /// 那句旁邊的筆、大時間旁邊的箭頭
        static let sideIcon: CGFloat = 20
        /// 開始鈕下面留給番茄堆的高（再加 Layout.bottomClear；番茄堆自己一直鋪到螢幕底）
        static let pileRoom: CGFloat = 84
        /// 大時間、開始鈕的字放不下時最多縮到幾成
        static let shrink: CGFloat = 0.5
    }

    /// 設定頁：標籤列那顆番茄，跟其他列的圖示一樣寬（VeggieKit 的 24）。
    enum SettingsPage {
        static let icon: CGFloat = 24
    }

    /// 筆記本：一行多高（跟著系統字級放大）。
    /// 專注筆記可以寫很長：收據上、那天的收據清單只露前幾行，結尾「…」；番茄架方塊上的筆記字淡一點。
    enum Notebook {
        static let line: CGFloat = 36
        static let receiptLines = 3
        static let listLines = 3
        static let blockFade = 0.75
    }

    /// 聚焦模式：兩個大數字中間一顆番茄。字級與番茄是「佔整個畫面寬的幾成」，番茄有上限。
    enum ZenLayout {
        static let digit: CGFloat = 0.252
        static let tomato: CGFloat = 0.17
        static let tomatoMax: CGFloat = 148
        /// 數字那一列多高（字級的幾成）：系統的行高上下太空
        static let digitRow: CGFloat = 0.91
        /// 點一下畫面，底下的鈕出現這麼久（秒）
        static let controlsSeconds = 3
    }

    /// 完整版那一頁：聚焦預覽的高佔它寬的幾成；矮手機（SE）另一組，才放得下四樣。
    enum Full {
        static let preview: CGFloat = 0.5
        static let previewShort: CGFloat = 0.4
        /// 扣掉安全區，比這個矮就算矮手機
        static let shortPage: CGFloat = 700
        /// 主按鈕的字放不下時最多縮到幾成
        static let shrink: CGFloat = 0.5
    }

    /// 鈴響頁：那張收據與下面的鈕。
    enum Bell {
        static let receiptWidth: CGFloat = 312
        static let tomato: CGFloat = 124
        /// 收據下緣一個鋸齒的高，也是它一半的寬
        static let tooth: CGFloat = 12
        /// 念頭、有人找那一列左邊的圓與裡面的圖示
        static let jotBadge: CGFloat = 36
        static let jotIcon: CGFloat = 20
        static let dash = StrokeStyle(lineWidth: DomyTokens.Size.hairline, dash: [4, 3])
        /// 寫給自己那句一行多高（跟著系統字級放大）
        static let line: CGFloat = 32
        static let buttonWidth: CGFloat = 264
        /// 字放不下時最多縮到幾成
        static let shrink: CGFloat = 0.5
        /// 收據的外框：紙邊描一圈，跟背景分得開（多米 12-10：「收據應該要描邊框」）
        static let edge: CGFloat = 1.5
        /// 「今天」那排小番茄最小、最大是 25 分鐘那顆的幾倍。比番茄堆窄：一排要排得下、看起來不亂
        static let dotMin = 0.7
        static let dotMax = 1.4

        /// 「今天」那排一顆小番茄多大：跟番茄堆同一個算法，面積跟分鐘走，所以半徑跟√分鐘走。
        /// 同一個標籤做了不同長度，大小就不同（多米 12-10：「相同類型但是不同時間，大小應該也要不同」）。
        static func dot(minutes: Double) -> CGFloat {
            let ratio = (max(0, minutes) / JarTuning.standard.sizeRefMinutes).squareRoot()
            return Tokens.Shape.celebrateDot * CGFloat(min(dotMax, max(dotMin, ratio)))
        }
    }

    /// 分析第一張的圓餅（甜甜圈）：多寬、環多粗、塊與塊之間的縫（同色的兩塊靠它分開）。
    enum Donut {
        static let size: CGFloat = 200
        static let ring: CGFloat = 32
        static let gap: CGFloat = 1.5
        /// 中間那句放不下時最多縮到幾成
        static let shrink: CGFloat = 0.5
    }
}

/// 成就：徽章、成就頁的格子、解鎖時從上面滑下來的提示。
extension Tokens {
    enum Achieve {
        static let badge: CGFloat = 56
        static let bannerBadge: CGFloat = 36
        /// 圖示佔徽章幾成；沒解鎖的小鎖佔幾成
        static let icon: CGFloat = 0.42
        static let lock: CGFloat = 0.22
        static let ringOn: CGFloat = 2
        static let ringOff: CGFloat = 1
        /// 解鎖的淡底、沒解鎖的淡底與框
        static let fillOn = 0.16
        static let fillOff = 0.12
        static let ringDim = 0.4
        /// 成就頁一格最窄多寬（放得下三欄）
        static let cell: CGFloat = 96
        static let bar: CGFloat = 8
        /// 提示停幾秒自己收
        static let bannerSeconds = 3.0
    }
}

/// 主題頁：每一列左邊那塊底色方塊與中間的主色圓、右邊四個小色塊；上面的預覽。
extension Tokens {
    enum ThemePage {
        static let swatch = Shape.tapMin
        static let swatchRadius = Shape.radiusButton
        static let dot: CGFloat = 22
        static let chip: CGFloat = 10
        static let chipRadius: CGFloat = 3
        static let chipGap: CGFloat = 3
        /// 右邊狀態那一格（勾、鎖）固定寬，字長的「試看中」自己撐開
        static let status: CGFloat = 20
        static let rowGap: CGFloat = 2
        static let previewTomato: CGFloat = 40
    }
}

/// 聚焦模式的「結束」：暗紅底、亮紅字，跟直向的「結束」一樣是紅的（多米 12-10：「結束要是紅色」）。
extension Tokens.Zen {
    static let endFill = Color(domyLight: 0x3A1714, domyDark: 0x3A1714)
    static let endText = Color(domyLight: 0xFF6B5E, domyDark: 0xFF6B5E)
}

/// 番茄架有字的方塊（天、3 天、週的時間軸，月檢視那天的列）的底色。
/// 紅比番茄本身深一階：番茄紅上的白字只有 4.01，這支 4.59（12-09 定）。其他四色照番茄本身。
extension Tokens.Tomato {
    static func block(_ color: TomatoColor) -> RGB {
        switch color {
        case .red: RGB(hex: 0xD63E27)
        case .orange, .yellow, .purple, .pink: body(color)
        }
    }
}
