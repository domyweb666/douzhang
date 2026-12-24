import SwiftUI

/// 半頁上緣那兩條：一條線、一條亮線（跟 PixelSlab 最上面那兩條一樣）。蓋在內容上面，
/// 內容往上捲時從它下面過去。純裝飾，不擋點擊，讀屏略過。
struct PixelSheetEdge: View {
    var body: some View {
        VStack(spacing: .zero) {
            Tokens.Pixel.line.frame(height: Tokens.Pixel.unit)
            Tokens.Pixel.parchHi.frame(height: Tokens.Pixel.unit)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension View {
    /// 半頁的外殼（介面改版 DD3）：中階羊皮紙的底、上緣兩條線、沒有圓角。
    /// SheetCard 與不走 SheetCard 的那幾張（日記、東西清單、筆記本）都套這個。
    /// 只管長相：高度、把手、怎麼關照各張原本的，這裡不設。
    func pixelSheetShell() -> some View {
        background(Tokens.Pixel.parch.ignoresSafeArea())
            .overlay(alignment: .top) { PixelSheetEdge() }
            .presentationCornerRadius(.zero)
    }
}

/// 清單裡的小圖框：亮階羊皮紙的像素框，裡面放一張像素圖。size 是線裡面的邊長。
/// 純裝飾，讀屏略過（旁邊有字）。
struct PixelSheetTile<Content: View>: View {
    var size = Tokens.PixelSheet.tile
    var unit = Tokens.Pixel.unitSmall
    @ViewBuilder var content: Content

    var body: some View {
        content
            .frame(width: size, height: size)
            .pixelFrame(fill: Tokens.Pixel.parchHi, unit: unit)
            .accessibilityHidden(true)
    }
}

private struct PixelSheetPressedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// 這一列正被按著：列右邊那顆小鈕（PixelSheetAct）跟著沉下去
    var pixelSheetPressed: Bool {
        get { self[PixelSheetPressedKey.self] }
        set { self[PixelSheetPressedKey.self] = newValue }
    }
}

/// 整列都能點的清單列：按下去不是整列變淡，是右邊那顆小鈕沉下去（不補間，手指一碰就到位）。
struct PixelSheetRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.environment(\.pixelSheetPressed, configuration.isPressed)
    }
}

/// 清單列右邊那顆小鈕的樣子（「蓋」「看樹」）：細線、小凸起。自己不收點擊，點的是整列；
/// 所在的那一列按不下去時畫成灰鈕。讀屏念的是外面那顆按鈕自己的名字。
struct PixelSheetAct: View {
    var text: String
    var look = PixelButtonLook.main

    @Environment(\.pixelSheetPressed) private var pressed
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Text(text)
            .font(Tokens.Pixel.fontMid)
            .foregroundStyle(ink)
            .lineLimit(1)
            .padding(.horizontal, Tokens.Layout.item)
            .frame(minWidth: Tokens.Pixel.buttonSmallWide, minHeight: Tokens.Pixel.buttonSmall)
            .pixelFrame(
                fill: fill,
                unit: Tokens.Pixel.unitSmall,
                depth: Tokens.Pixel.depthSmall,
                sunk: pressed
            )
    }

    private var fill: Color {
        guard isEnabled else { return Tokens.Pixel.parchLo }
        return look == .main ? Tokens.Pixel.main : Tokens.Pixel.parchHi
    }

    private var ink: Color {
        guard isEnabled else { return Tokens.Pixel.dimLabel }
        return look == .main ? Tokens.Pixel.onMain : Tokens.Pixel.ink
    }
}

/// 半頁裡並排的兩顆紙鈕之一（「搬到別塊地」「拆掉」）：字放不下會換行，兩顆一樣高（PixelSheetPair）。
struct PixelSheetPaper: View {
    var label: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .padding(.horizontal, Tokens.Layout.item)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .buttonStyle(PixelButtonStyle(look: .paper, size: .mid))
    }
}

/// 並排的那一排鈕：平常左右排、一樣高；輔助使用的大字級改成上下排。只有一顆就佔滿整排。
struct PixelSheetPair<Content: View>: View {
    @ViewBuilder var content: Content

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Tokens.Layout.group))
            : AnyLayout(HStackLayout(spacing: Tokens.Layout.group))
        layout { content }
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// 整頁部落物資條右邊那顆「換」：淡金底的像素框（現在可以點的），跟物資條一樣高。
/// 讀屏念「換物資」。按下變淡，跟上面那一排牌子一樣。
struct PixelSheetSwapButton: View {
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(WordsPixelSheet.swap)
                .font(Tokens.Pixel.fontMid)
                .foregroundStyle(Tokens.Pixel.ink)
                .frame(minWidth: Tokens.Pixel.stockTall, minHeight: Tokens.Pixel.stockTall)
                .pixelFrame(fill: Tokens.Pixel.goldSoft)
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(WordsTree.swapTitle)
    }
}

/// 一行小字前面帶一個標籤色的色塊（「穀子 50 份」）。色塊純裝飾。
struct PixelSheetGoodsLine: View {
    var color: TomatoColor
    var text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Tokens.Layout.item) {
            PixelSwatch(color: Tokens.Tomato.fill(color), size: Tokens.PixelSheet.swatchSmall)
            Text(text)
                .font(Tokens.PixelSheet.noteFont)
                .foregroundStyle(Tokens.Pixel.inkSub)
        }
    }
}
