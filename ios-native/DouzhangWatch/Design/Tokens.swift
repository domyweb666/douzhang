import SwiftUI

/// 毫秒時刻，跟 app 的同一種（app 那份在 Core/AppState，連著整份資料型別，錶編不進來）。
typealias Millis = Double

/// Shared/PixelCells 拼數字要的那一個數，跟 app 的 WidgetTokens.digitGap 同一個。
enum WidgetTokens {
    static let digitGap = 2
}

/// 這一面還有多少空位：放不下就先縮小營火，再不行就收掉（WatchPage 挑）。
enum WatchRoom {
    case full, small, bare
}

private struct WatchRoomKey: EnvironmentKey {
    static let defaultValue = WatchRoom.full
}

extension EnvironmentValues {
    var watchRoom: WatchRoom {
        get { self[WatchRoomKey.self] }
        set { self[WatchRoomKey.self] = newValue }
    }
}

/// 錶上的設計代號：夜裡的營火那組固定色（Shared/NightInks），字級用系統的樣式、跟著錶的字級走。
enum WatchTokens {
    // MARK: 顏色

    static let night = color(NightInks.night)
    static let ink = color(NightInks.ink)
    static let inkSub = color(NightInks.inkSub)
    static let line = color(NightInks.line)
    static let gold = color(NightInks.gold)
    static let goldLit = color(NightInks.goldLit)
    static let onGold = color(NightInks.onGold)
    static let track = color(NightInks.track)
    static let ground = color(NightInks.ground)

    private static let channel = 255.0

    static func color(_ hex: UInt32) -> Color {
        Color(
            .sRGB,
            red: Double(hex >> 16 & 0xFF) / channel,
            green: Double(hex >> 8 & 0xFF) / channel,
            blue: Double(hex & 0xFF) / channel
        )
    }

    // MARK: 字

    static let head = Font.title2.weight(.heavy)
    static let button = Font.headline.weight(.heavy)
    static let tag = Font.headline
    static let note = Font.footnote
    static let unit = Font.title3.weight(.heavy)
    /// 再長就縮小，不要被切掉
    static let smallestScale = 0.6

    // MARK: 間距與尺寸

    static let tight: CGFloat = 4
    static let gap: CGFloat = 8
    static let side: CGFloat = 6
    /// 能按的最矮多高
    static let touch: CGFloat = 48
    /// 主按鈕：外框多粗、下緣多厚
    static let edge: CGFloat = 3
    static let depth: CGFloat = 3
    /// 標籤的色塊與外面那圈線
    static let swatch: CGFloat = 12
    static let swatchEdge: CGFloat = 2
    /// 倒數一格幾點；滿一百分鐘多一個字，換小一號
    static let digit: CGFloat = 4
    static let digitSmall: CGFloat = 3
    static let digitLongFrom = 6
    static let bar: CGFloat = 8
    /// 營火、村民一格幾點；三樣中間
    static let fire: CGFloat = 3
    static let folk: CGFloat = 3
    /// 小錶放不下時的那一號
    static let fireSmall: CGFloat = 2
    static let folkSmall: CGFloat = 2
    static let campGap: CGFloat = 5
    static let groundTall: CGFloat = 4
    /// 按不下去的時候多淡
    static let off = 0.45
    static let pressed = 0.7

    // MARK: 秒

    /// 剛打開時先等連線接好，過了這麼久還沒接上才說 iPhone 不在旁邊
    static let farAfter = 2.0
    /// 待機沒有東西在走，畫面多久重算一次；倒數時一秒一次
    static let slowPace = 60.0
    static let pace = 1.0
}
