import SwiftUI

extension Tokens {
    /// 畫面的顏色。前面十二個跟著主題換：每次讀都去拿現在那套（ThemeState），
    /// 畫面在 body 裡讀到就會登記，換主題時自己重畫，各畫面不用改。
    /// 後面四個不跟主題換，八套都一樣。
    enum Colors {
        private static var now: ThemePalette {
            ThemeState.shared.palette
        }

        static var background: Color {
            now.background
        }

        static var card: Color {
            now.card
        }

        static var textPrimary: Color {
            now.textPrimary
        }

        static var textSecondary: Color {
            now.textSecondary
        }

        static var textTertiary: Color {
            now.textTertiary
        }

        static var separator: Color {
            now.separator
        }

        /// 第二顆按鈕、膠囊
        static var fillButton: Color {
            now.fillButton
        }

        /// 主要按鈕底：每個畫面只出現一次
        static var accent: Color {
            now.accent
        }

        static var onAccent: Color {
            now.onAccent
        }

        /// 可點的強調文字、選中的字
        static var accentText: Color {
            now.accentText
        }

        /// 選中的選項膠囊、選中的那天
        static var soft: Color {
            now.soft
        }

        static var danger: Color {
            now.danger
        }

        static let fieldBorder = DomyTokens.Neutral.fieldBorder
        /// 計時中「結束」鈕的淡紅底，上面是 danger 的字（多米 12-10：「結束要是紅色」）。兩種外觀字底對比都過 4.5
        static let dangerSoft = Color(domyLight: 0xFBE3E0, domyDark: 0x4A1F1B)
        static let disabledText = DomyTokens.Neutral.textDisabled
        /// 半頁後面的遮罩、浮起來的提示的影子
        static let shadow = DomyTokens.Neutral.shadow
    }
}
