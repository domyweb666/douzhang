import SwiftUI
import UIKit

/// 番茄四色（標籤色）：番茄堆、選色那排、番茄架方塊、分析、進度環都用這組。
/// 12-13 多米定：直接用蒜日子每套主題的四個類別色，順序工作、生活、娛樂、休息；淺色、深色各一個值。
/// 淺色模式上面白字，深色模式上面深字（蒜日子的 onKnownCategory），對比都過 4.5。
/// 色碼集中寫在 Themes.swift 每套的 tomatoes 那一欄，照抄蒜日子 App/Support/Theme.swift 的 categories。
enum TomatoTone: Int, CaseIterable {
    case work, life, play, rest
}

/// 一色的淺色、深色兩個值。
struct TintPair: Equatable {
    let light: RGB
    let dark: RGB

    init(light: RGB, dark: RGB) {
        self.light = light
        self.dark = dark
    }

    init(_ light: UInt32, _ dark: UInt32) {
        self.init(light: RGB(hex: light), dark: RGB(hex: dark))
    }

    func rgb(dark isDark: Bool) -> RGB {
        isDark ? dark : light
    }

    /// 跟著深淺模式換的顏色
    var color: Color {
        let lightColor = light.uiColor
        let darkColor = dark.uiColor
        return Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? darkColor : lightColor
        })
    }

    /// 兩個值各自往 other 靠 mix（計時中由青轉成標籤色、作廢圈的框）
    func mixed(_ mix: Double, from other: RGB) -> TintPair {
        TintPair(
            light: Grow.ripeColor(mix, unripe: other, ripe: light),
            dark: Grow.ripeColor(mix, unripe: other, ripe: dark)
        )
    }
}

struct TomatoTints: Equatable {
    let work: TintPair
    let life: TintPair
    let play: TintPair
    let rest: TintPair
    /// 先建好的顏色：番茄堆醒著每一格每顆都要拿，不每格現建（效能審查甲5）。順序同 TomatoTone
    private let fills: [Color]

    /// 每一色是（淺色, 深色）
    init(
        work: (UInt32, UInt32),
        life: (UInt32, UInt32),
        play: (UInt32, UInt32),
        rest: (UInt32, UInt32)
    ) {
        let four = [work, life, play, rest].map { TintPair($0.0, $0.1) }
        self.work = four[0]
        self.life = four[1]
        self.play = four[2]
        self.rest = four[3]
        fills = four.map(\.color)
    }

    static func == (lhs: TomatoTints, rhs: TomatoTints) -> Bool {
        lhs.work == rhs.work && lhs.life == rhs.life && lhs.play == rhs.play && lhs.rest == rhs.rest
    }

    func pair(_ color: TomatoColor) -> TintPair {
        switch color.tone {
        case .work: work
        case .life: life
        case .play: play
        case .rest: rest
        }
    }

    func rgb(_ color: TomatoColor, dark: Bool) -> RGB {
        pair(color).rgb(dark: dark)
    }

    /// 跟著深淺模式換的顏色（先建好的那份）
    func color(_ color: TomatoColor) -> Color {
        fills[color.tone.rawValue]
    }
}

extension TomatoColor {
    /// 顯示時是四色哪一格。存檔的值不改、不改寫使用者的資料，舊的五個值在這裡對到四色之一。
    var tone: TomatoTone {
        switch self {
        case .purple, .pink: .work
        case .blue: .life
        case .red, .orange: .play
        case .yellow: .rest
        }
    }

    /// 選色那排的四顆、新標籤輪的顏色：工作、生活、娛樂、休息
    static let choices: [TomatoColor] = [.purple, .blue, .red, .yellow]
}

extension RGB {
    var uiColor: UIColor {
        UIColor(red: red, green: green, blue: blue, alpha: 1)
    }
}
