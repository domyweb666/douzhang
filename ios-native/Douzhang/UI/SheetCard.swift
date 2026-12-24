import SwiftUI

/// 半頁的內容：標題，下面是各張半頁自己的東西。沒有副標：半頁不放常駐的說明字。放在系統的 .sheet 裡，
/// 高度跟著內容走；內容太高或鍵盤開著放不下時可以往上拉成整頁、裡面可捲。
/// 介面改版 DD3：外殼換成像素半頁（中階羊皮紙、上緣兩條線、沒有圓角），標題換粗字。
/// 高度的算法、把手、怎麼關都沒動。
struct SheetCard<Content: View>: View {
    var title: String
    @ViewBuilder var content: Content

    @State private var fitted: CGFloat = Tokens.Shape.sheetScrollMax

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: .zero) {
                Text(title)
                    .font(Tokens.PixelSheet.titleFont)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .accessibilityAddTraits(.isHeader)
                content.padding(.top, Tokens.Space.card)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Tokens.Space.screen)
            .padding(.top, Tokens.Space.xl)
            .padding(.bottom, Tokens.Space.l)
            // 像素按鈕按下去是整顆往下沉，晚到看得出來：手指一碰就交給按鈕，不等 0.15 秒
            .background(PromptTouches())
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.height
            } action: { height in
                fitted = height
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .pixelSheetShell()
        .presentationDetents([.height(fitted), .large])
        .presentationDragIndicator(.visible)
    }
}

/// 半頁裡的一列：左邊主字、右邊選中打勾。
struct SheetRow: View {
    var title: String
    var selected = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Tokens.Space.m) {
                Text(title)
                    .font(Tokens.PixelSheet.rowFont)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if selected {
                    Text(Words.check)
                        .font(Tokens.Fonts.bodyStrong)
                        .foregroundStyle(Tokens.Pixel.main)
                }
            }
            .padding(.vertical, Tokens.Space.m)
            .frame(minHeight: Tokens.Shape.row)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) { PixelDivider() }
        }
        .buttonStyle(FadeStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
