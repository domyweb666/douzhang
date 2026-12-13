import SwiftUI

/// 一套主題的五色番茄（標籤色）：番茄堆、選色那排、番茄架方塊、分析、進度環都用這組。
/// 12-13 起跟著主題換（多米：「選定主題配色，會影響標籤編輯那排番茄的配色，以及番茄架日曆方塊的顏色」）。
/// 七套上面一律白字，每色對白字都過 4.5。不分深淺模式，跟原本一樣是固定的 RGB。
/// 色碼集中寫在 Themes.swift 每套的 tomatoes 那一欄，要改就改那裡。
struct TomatoTints: Equatable {
    let red: RGB
    let orange: RGB
    let yellow: RGB
    let purple: RGB
    let pink: RGB
    /// 先建好的顏色：番茄堆醒著每一格每顆都要拿，不每格現建（效能審查甲5）。順序同 TomatoColor
    private let fills: [Color]

    init(red: UInt32, orange: UInt32, yellow: UInt32, purple: UInt32, pink: UInt32) {
        let five = [red, orange, yellow, purple, pink].map(RGB.init(hex:))
        self.red = five[0]
        self.orange = five[1]
        self.yellow = five[2]
        self.purple = five[3]
        self.pink = five[4]
        fills = five.map(\.color)
    }

    func rgb(_ color: TomatoColor) -> RGB {
        switch color {
        case .red: red
        case .orange: orange
        case .yellow: yellow
        case .purple: purple
        case .pink: pink
        }
    }

    func color(_ color: TomatoColor) -> Color {
        fills[Self.slot(color)]
    }

    private static func slot(_ color: TomatoColor) -> Int {
        switch color {
        case .red: 0
        case .orange: 1
        case .yellow: 2
        case .purple: 3
        case .pink: 4
        }
    }
}
