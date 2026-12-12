import SwiftUI
import UIKit

/// 成就：設定頁的成就卡、所有成就、詳情、拿到那一條（多米 12-13：跟豆鍵一模一樣）。
/// 數字照抄豆鍵 App/Achievements/AchievementStyle.swift 與它的成就原型.html（.ach）。
/// 深綠底、奶油字、金色固定一組，不跟外觀與主題換；色碼只寫在這裡（.swiftlint.yml 的例外名單）。
extension Tokens {
    enum Achieve {
        // MARK: 顏色

        /// 深綠漸層上、下
        static let top = Color(domyLight: 0x0F4A36, domyDark: 0x0C3F2E)
        static let bottom = Color(domyLight: 0x062A20, domyDark: 0x04211A)
        static let background = LinearGradient(
            colors: [top, bottom], startPoint: .top, endPoint: .bottom
        )
        /// 奶油色字
        static let cream = fixed(0xF8EAD2)
        static let creamSecondary = cream.opacity(0.64)
        static let creamTertiary = cream.opacity(0.42)
        /// 金色：日期膠囊、按鈕、進度環、「新」
        static let gold = fixed(0xF3C969)
        static let onGold = fixed(0x133524)
        /// 深綠上的白卡、分隔線
        static let card = Color.white.opacity(0.07)
        static let separator = cream.opacity(0.13)
        /// 沒拿到的剪影（驚喜型更淡）、上面的問號、進度環的底
        static let silhouette = Color.white.opacity(0.15)
        static let silhouetteSecret = Color.white.opacity(0.1)
        static let secretMark = cream.opacity(0.72)
        static let ringTrack = Color.white.opacity(0.16)
        /// 拿到那一條
        static let banner = LinearGradient(
            colors: [fixed(0x14573F), fixed(0x0B3A2B)], startPoint: .top, endPoint: .bottom
        )
        static let stickerShadow = Color.black.opacity(0.36)
        static let bannerShadow = Color.black.opacity(0.28)
        /// 詳情後面那圈亮光：拿到的亮一點
        static let glowGot = cream.opacity(0.16)
        static let glowLocked = cream.opacity(0.05)
        /// 沒拿到的反光淡一點
        static let glareLocked = 0.35

        // MARK: 尺寸（貼紙跟著系統字級放大）

        /// 所有成就一格的貼紙
        static let sticker: CGFloat = 116
        /// 設定頁那一排：一張小卡多寬、貼紙多大
        static let stripCard: CGFloat = 128
        static let stripSticker: CGFloat = 88
        /// 拿到那一條的貼紙
        static let bannerSticker = DomyTokens.Space.s12 + DomyTokens.Space.s1
        /// 所有成就最上面那個大數字
        static let scoreSize: CGFloat = 64
        /// 詳情的大貼紙：佔那塊的幾成、最大多大；那塊最矮多高
        static let detailShare: CGFloat = 0.9
        static let detailMax: CGFloat = 290
        static let stageMin: CGFloat = 160
        static let glowCenter = UnitPoint(x: 0.5, y: 0.58)
        static let glowRadius: CGFloat = 260
        /// 貼紙裡的比例（佔貼紙邊長幾成）：影子、問號、進度環
        static let shadowRadius: CGFloat = 0.035
        static let shadowY: CGFloat = 0.04
        static let markSize: CGFloat = 0.4
        static let markLift: CGFloat = 0.02
        static let ringLine: CGFloat = 0.06
        static let ringSide: CGFloat = 0.42
        static let ringText: CGFloat = 0.14
        static let pillLine: CGFloat = 1.5
        static let bannerShadowRadius: CGFloat = 10
        static let bannerShadowY: CGFloat = 8

        // MARK: 間距、圓角

        private static let half = DomyTokens.Space.s1 / 2
        /// 所有成就一格：左右、上、下
        static let cardPadH = DomyTokens.Space.s2 + half
        static let cardPadTop = DomyTokens.Space.s3
        static let cardPadBottom = DomyTokens.Space.s3 + half
        /// 設定頁成就卡：標題列左右、那一排左右與兩張的間距、小卡左右
        static let entryPadH = DomyTokens.Space.s4 + half
        static let stripPadH = DomyTokens.Space.s3 + half
        static let stripGap = DomyTokens.Space.s2 + half
        static let stripCardPadH = DomyTokens.Space.s1 + half
        static let stripCardPadBottom = DomyTokens.Space.s2 + half
        /// 金框膠囊左右；「新」上下
        static let pillPadH = DomyTokens.Space.s2 + half
        static let tagPadV = half
        /// 拿到那一條上下；兩行字之間
        static let bannerPadV = DomyTokens.Space.s1 + half
        static let lineGap = half
        static let corner = DomyTokens.Radius.xxl
        static let stripCorner = DomyTokens.Radius.lg
        static let bannerCorner = DomyTokens.Radius.xxl + DomyTokens.Space.s2

        // MARK: 角度與手勢（度）

        static let bannerTilt = -6.0
        /// 詳情大貼紙平放時斜一點；沒人碰時微微轉著（照原型）
        static let detailTilt = -4.0
        static let restX = 6.0
        static let restY = -12.0
        /// 拖著轉最多幾度、手指走一點轉幾度、透視
        static let tiltLimit = 34.0
        static let tiltPerPoint = 0.3
        static let perspective: CGFloat = 0.6
        /// 新拿到的貼上來之前：放大、轉、往上
        static let stickScale: CGFloat = 1.4
        static let stickTurn = -16.0
        static let stickLift: CGFloat = -36

        // MARK: 反光（原型 .glare 的 background-position 換算）

        static let glareStops: [Gradient.Stop] = [
            .init(color: .white.opacity(0), location: 0.4),
            .init(color: .white.opacity(0.5), location: 0.485),
            .init(color: .white.opacity(0.12), location: 0.51),
            .init(color: .white.opacity(0), location: 0.58),
        ]

        /// 亮帶中心在哪：轉到底就掃出貼紙外
        static func glareCenter(_ tiltY: Double) -> Double {
            1.4925 - 2 * (0.5 - tiltY / tiltLimit * 0.45)
        }

        static let glareSpan = 1.36
        static let glareTop = -0.13
        static let glareBottom = 1.13

        // MARK: 動畫（彈簧一定寫秒數，不寫是 0.5 秒）

        /// 拿到那一條滑下來、收起來
        static let bannerMotion = Animation.spring(duration: 0.38, bounce: 0.2)
        /// 大貼紙放開手彈回原本的角度
        static let settle = Animation.spring(duration: 0.5, bounce: 0.3)
        /// 新拿到的貼紙「啪」貼上來；等全螢幕蓋上來再開始
        static let stick = Animation.spring(duration: 0.62, bounce: 0.35).delay(0.2)
        /// 那一條幾秒後自己收
        static let bannerSeconds = 5.0

        // MARK: 字

        static let pill = DomyTokens.TypeScale.caption.font.weight(.semibold)
        static let newTag = DomyTokens.TypeScale.caption.font.weight(.bold)

        static func score(_ size: CGFloat) -> Font {
            Font.system(size: size, weight: .bold)
        }

        static func mark(_ sticker: CGFloat) -> Font {
            Font.system(size: sticker * markSize, weight: .bold, design: .rounded)
        }

        static func ringPercent(_ sticker: CGFloat) -> Font {
            Font.system(size: sticker * ringText, weight: .bold).monospacedDigit()
        }

        private static func fixed(_ hex: UInt32) -> Color {
            Color(uiColor: UIColor(domyHex: hex))
        }
    }
}
