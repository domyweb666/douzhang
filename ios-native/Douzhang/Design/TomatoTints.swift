import SwiftUI
import UIKit

/// 番茄五色（標籤色）：紅、黃、橘、綠、粉（12-15 多米給的色票 V1.1）。五種番茄就是五種分類。
/// 同一顆番茄有兩組顏色，角色是同一個、只有身體色不一樣：
/// - 鮮豔那組（vibrant）：主頁的番茄堆、選色那排、鈴響頁、設定裡的標籤、動態島，還有分析頁。
/// - 低飽和那組（muted）：番茄架的月曆、時間軸、當天清單。
///   12-15 配色第二版，多米在比較稿上選 A：亮度壓到蒜日子類別色那麼深，五個原色都配白字；
///   分析頁的長條、標籤列改回鮮豔那組。
/// 七套主題都用同一組番茄色，不跟主題換；深色模式也是同一個色碼（色票沒給深色值，亮度本來就夠）。
/// 計時中的番茄與環固定綠黃紅，見 TomatoRipening.swift。
/// 方塊上的字照填色挑白字或深字，兩個都不到 4.5 時用全黑（TagShades.swift 的 onBody）。
/// 同一色有第二、第三個標籤時分淺一階、深一階（Core/TagTint.swift、TagShades.swift），字照填色挑。
enum TomatoTone: Int, CaseIterable {
    case red, yellow, orange, green, pink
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

    /// 兩個值各自往 other 靠 mix（作廢圈的框）
    func mixed(_ mix: Double, from other: RGB) -> TintPair {
        TintPair(
            light: Grow.ripeColor(mix, unripe: other, ripe: light),
            dark: Grow.ripeColor(mix, unripe: other, ripe: dark)
        )
    }
}

struct TomatoTints: Equatable {
    let red: TintPair
    let yellow: TintPair
    let orange: TintPair
    let green: TintPair
    let pink: TintPair
    /// 先建好的顏色：番茄堆醒著每一格每顆都要拿，不每格現建（效能審查甲5）。
    /// 每色三階（原色、淺一階、深一階），順序同 TomatoTone；onFills 是方塊上的字色，同一個順序
    private let fills: [Color]
    private let onFills: [Color]

    /// 每一色一個色碼，淺色、深色模式都用它
    init(red: UInt32, yellow: UInt32, orange: UInt32, green: UInt32, pink: UInt32) {
        let five = [red, yellow, orange, green, pink].map { TintPair($0, $0) }
        self.red = five[0]
        self.yellow = five[1]
        self.orange = five[2]
        self.green = five[3]
        self.pink = five[4]
        let shades = five.flatMap { base in (0 ..< TagTint.steps).map { base.shaded($0) } }
        fills = shades.map(\.color)
        onFills = shades.map(\.onBody.color)
    }

    /// 主頁：鮮豔色（色票 3.1 Vibrant Palette）
    static let vibrant = TomatoTints(
        red: 0xF04438,
        yellow: 0xFFC928,
        orange: 0xF28B45,
        green: 0x83B95A,
        pink: 0xE99BC0
    )

    /// 番茄架：跟鮮豔那組同色相、壓深壓低彩度（配色第二版 A）。
    /// 磚紅、芥末、陶土、橄欖綠、深莓粉，原色配白字都過 4.5（最低是橘 4.62）
    static let muted = TomatoTints(
        red: 0xA54139,
        yellow: 0x8A6D26,
        orange: 0xAC6230,
        green: 0x557343,
        pink: 0xA4587D
    )

    static func == (lhs: TomatoTints, rhs: TomatoTints) -> Bool {
        lhs.red == rhs.red && lhs.yellow == rhs.yellow && lhs.orange == rhs.orange
            && lhs.green == rhs.green && lhs.pink == rhs.pink
    }

    func pair(_ color: TomatoColor) -> TintPair {
        switch color.tone {
        case .red: red
        case .yellow: yellow
        case .orange: orange
        case .green: green
        case .pink: pink
        }
    }

    func rgb(_ color: TomatoColor, dark: Bool) -> RGB {
        pair(color).rgb(dark: dark)
    }

    /// 跟著深淺模式換的顏色（先建好的那份）
    func color(_ tag: TomatoColor) -> Color {
        color(TagTint(color: tag))
    }

    // MARK: 同色分深淺（Core/TagTint.swift）

    func pair(_ tint: TagTint) -> TintPair {
        pair(tint.color).shaded(tint.step)
    }

    func rgb(_ tint: TagTint, dark: Bool) -> RGB {
        pair(tint).rgb(dark: dark)
    }

    func color(_ tint: TagTint) -> Color {
        fills[slot(tint)]
    }

    /// 番茄架方塊上的字色：照這一階的填色挑白字或深字
    func onBody(_ tint: TagTint) -> Color {
        onFills[slot(tint)]
    }

    private func slot(_ tint: TagTint) -> Int {
        tint.color.tone.rawValue * TagTint.steps + tint.step % TagTint.steps
    }
}

extension TomatoColor {
    /// 顯示時是五色哪一格。存檔的值不改、不改寫使用者的資料：
    /// 12-15 以前存的紫畫成粉番茄、藍畫成綠番茄，其他照字面。
    var tone: TomatoTone {
        switch self {
        case .red: .red
        case .yellow: .yellow
        case .orange: .orange
        case .green, .blue: .green
        case .pink, .purple: .pink
        }
    }

    /// 選色那排的五顆、新標籤輪的顏色：紅、黃、橘、綠、粉（色票的順序）
    static let choices: [TomatoColor] = [.red, .yellow, .orange, .green, .pink]
}
