import SwiftUI

/// 付費頁的聚焦模式預覽：真的時鐘排版、真的旗子，資料寫死成範例。
/// 介面改版 DD6 只把外殼換成像素框；裡面照舊是真的聚焦時鐘（聚焦模式這一輪沒改，預覽要跟買到的一樣）。
/// 一張不會動的圖：不跑計時、不看感測器、不轉方向，所以旗子用 FlagView 照範例的進度縮。
struct FullPreview: View {
    var width: CGFloat
    var height: CGFloat

    private var progress: Double {
        1 - Params.FullSample.leftMs / Params.FullSample.totalMs
    }

    private var ripeness: RGB {
        Tokens.Tomato.ripeningRGB(progress)
    }

    var body: some View {
        // 線算在這一塊的大小裡：裡面的寬高各扣掉兩條線，整塊還是外面給的那麼大
        let edge = Tokens.Pixel.unit * 2
        let inner = max(0, width - edge)
        VStack(spacing: Tokens.Layout.item) {
            ZenClock(
                parts: TimeText.clockParts(Params.FullSample.leftMs),
                screen: inner,
                width: inner,
                gap: Tokens.Layout.item
            ) { size in
                FlagView(fill: ripeness, size: size)
                    .scaleEffect(CGFloat(Grow.scale(progress)))
            }
            // 「範例」寫在這一行，不放角落：小手機或字放大時，角落的字會壓到數字
            Text(Words.fullSampleDoing)
                .font(Tokens.Fonts.caption)
                .foregroundStyle(Tokens.Zen.dim)
                .lineLimit(1)
        }
        .frame(width: inner, height: max(0, height - edge))
        // 像素框：深色外觀的紙也接近黑，靠外面那一圈線看得出是一塊
        .pixelFrame(fill: Tokens.Zen.background)
        // 這是一張圖，數字不跟系統字級放大，圖裡的小字也不放到撐破
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Words.fullSampleA11y(TimeText.mmss(Params.FullSample.leftMs)))
        .accessibilityAddTraits(.isImage)
    }
}
