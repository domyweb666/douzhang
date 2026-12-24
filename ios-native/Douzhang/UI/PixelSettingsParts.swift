import SwiftUI
import VeggieKit

/// 設定頁一列的樣子（介面改版 DD6，取代全家共用的 VeggieRow 那個長相）：
/// 粗字的名字、右邊次要色的值、列尾的像素小圖示（往下一頁、跳出 app）。稿子的列前面沒有圖示。
/// 只畫樣子，點了做什麼由外面包的 Button、Link、Menu 決定。字放大時整列跟著長高。
struct PixelSettingsRow: View {
    var label: String
    var value: String?
    var tail = VeggieRow.Accessory.none
    /// 紅字：只有清除所有資料
    var danger = false

    var body: some View {
        HStack(spacing: Tokens.PixelSettings.rowGap) {
            Text(label)
                .font(Tokens.PixelSettings.rowFont)
                .foregroundStyle(danger ? Tokens.Pixel.danger : Tokens.Pixel.ink)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let value {
                Text(value)
                    .font(Tokens.PixelSettings.valueFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                    .multilineTextAlignment(.trailing)
            }
            PixelSettingsTail(tail: tail)
        }
        .padding(.vertical, Tokens.Layout.item)
        .frame(minHeight: Tokens.PixelSettings.rowTall)
        .contentShape(Rectangle())
    }
}

/// 列尾的小圖示：往下一頁是箭頭、跳出 app 是往外的箭頭、不能點的什麼都沒有。
struct PixelSettingsTail: View {
    var tail: VeggieRow.Accessory
    var color = Tokens.Pixel.inkSub

    var body: some View {
        switch tail {
        case .none:
            EmptyView()
        case .push:
            PixelGlyphView(kind: .forward, size: Tokens.PixelSettings.glyph)
                .foregroundStyle(color)
        case .external:
            PixelSettingsGlyphView(kind: .outward)
                .foregroundStyle(color)
        }
    }
}

/// 面板下面、面板上面的那種小字：出錯與結果的那一行、「休息怎麼算」這種小標。
struct PixelSettingsNote: View {
    var text: String
    /// 小標比較粗
    var strong = false
    /// 出了問題才用紅字
    var danger = false

    var body: some View {
        Text(text)
            .font(strong ? Tokens.PixelSettings.capFont : Tokens.PixelSettings.noteFont)
            .foregroundStyle(danger ? Tokens.Pixel.danger : Tokens.Pixel.inkSub)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// 選著的那一個外面那一圈（主題卡上的色塊）：離框的線 pickGap、圈本身一個 unit 粗。
/// 圈畫在外面、不佔位子（先往外撐再收回來）：七個排成一排時寬度只算色塊自己，換選的時候旁邊不會跳。
struct PixelSettingsPick: ViewModifier {
    var isOn: Bool

    func body(content: Content) -> some View {
        let reach = Tokens.Pixel.pickGap + Tokens.Pixel.unit
        content
            .padding(reach)
            .overlay {
                if isOn {
                    Rectangle().strokeBorder(Tokens.Pixel.pick, lineWidth: Tokens.Pixel.unit)
                }
            }
            .padding(-reach)
    }
}

extension VeggieStyle {
    /// 全家共用元件（頁尾、其他 app 那一頁）在像素介面底下照羊皮紙畫。
    /// 每次讀都重新拿顏色：換主題後跟著換。
    static var pixel: VeggieStyle {
        VeggieStyle(
            textPrimary: Tokens.Pixel.ink,
            textSecondary: Tokens.Pixel.inkSub,
            textTertiary: Tokens.Pixel.dimLabel,
            accent: Tokens.Pixel.main,
            destructive: Tokens.Pixel.danger,
            canvas: Tokens.Pixel.parch,
            surface: Tokens.Pixel.parchHi,
            body: Tokens.Fonts.body,
            headline: Tokens.Fonts.bodyStrong,
            subheadline: Tokens.Fonts.sub,
            footnote: Tokens.Fonts.caption,
            rowHeight: Tokens.PixelSettings.rowTall
        )
    }
}
