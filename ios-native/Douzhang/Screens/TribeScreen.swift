import SwiftUI

/// 整頁部落：休息畫面那張卡（TripRestCard）打開的。剛拿到物資的那幾分鐘就能蓋。
/// 跟待機那頁背景是同一個 TribeYard，鋪滿整個螢幕；上面一排時代名與「關閉」，再一排物資。
/// 共用同一份 TribeDesk：在這裡蓋的，關掉回去首頁就是那個樣子。
/// 休息到點回到待機，這一頁留著（正蓋到一半不把人趕走）；開始計時、響了才自己收（HomeTribe）。
struct TribeScreen: View {
    @Environment(TribeDesk.self) private var desk
    @Environment(\.dismiss) private var dismiss
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        ZStack(alignment: .top) {
            Tokens.Colors.background.ignoresSafeArea()
            GeometryReader { proxy in
                TribeYard(
                    horizonY: TribeScreen.horizon(proxy.size, displayScale: displayScale),
                    paused: false
                )
            }
            .ignoresSafeArea()
            header
        }
        // 點擺出來的東西、有話要問的村民
        .background { TripPanelHost(desk: desk) }
        .overlay(alignment: .top) {
            TribeToastLine(toast: desk.toast)
                .padding(.horizontal, Tokens.Layout.screenMargin)
        }
    }

    /// 只佔最上面那一塊；下面的地照樣點得到。
    private var header: some View {
        VStack(spacing: Tokens.Layout.group) {
            HStack(spacing: Tokens.Layout.group) {
                if let era = desk.snapshot?.era {
                    Text(WordsTribe.eraName(era))
                        .font(Tokens.Fonts.title3)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                        .lineLimit(1)
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer(minLength: .zero)
                SoftPill(label: Words.close, a11yLabel: Words.close) { dismiss() }
            }
            if let shot = desk.snapshot {
                TribeStockRow(stocks: shot.stocks, bump: desk.bump)
            }
        }
        .padding(.horizontal, Tokens.Layout.screenMargin)
        .padding(.top, Tokens.Space.m)
        // 字再放大，物資列會蓋到地上
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        // 在這一頁點到精怪：說明半頁由這一頁開（地塊的半頁在 TribeYard，不掛在同一個 View 上）
        .modifier(TribeMeetSheet(desk: desk))
    }

    /// 地平線放多高：地面照原本的高度貼著底；畫面太矮放不下，天空至少留整頁的 coverSky。
    static func horizon(_ size: CGSize, displayScale: CGFloat) -> CGFloat {
        let ground = PixelFieldLayout.naturalGround(width: size.width, displayScale: displayScale)
        return max(size.height - ground, size.height * Tokens.TribePage.coverSky)
    }
}
