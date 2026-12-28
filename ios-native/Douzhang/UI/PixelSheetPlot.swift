import SwiftUI

/// 工地半頁最上面那一塊（介面改版 DD3，照稿子的 mkSite）：左邊大圖框裡是長到幾成的那一棟，
/// 右邊由上到下是「蓋到一半」、物資名與點陣數字的份數、進度條。
struct PixelSheetSiteHead: View {
    var built: TribeBuilt

    var body: some View {
        HStack(spacing: Tokens.PixelSheet.tileGap) {
            PixelSheetTile(size: Tokens.PixelSheet.tileLarge, unit: Tokens.Pixel.unit) {
                PixelRise(
                    god: built.god,
                    tier: built.tier,
                    color: built.color,
                    share: built.share,
                    size: Tokens.PixelSheet.tileLarge
                )
            }
            VStack(alignment: .leading, spacing: Tokens.Layout.item) {
                Text(WordsTribeUI.halfway)
                    .font(Tokens.PixelSheet.capFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                amount
                TribeBar(share: built.share, color: Tokens.Goods.fill(built.goods))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// 「穀子 75／300」：色塊、物資名、點陣數字（放不下就退一階畫小一點）。讀屏整行念原本那一句。
    private var amount: some View {
        let text = WordsPixelSheet.ratio(built.paid, of: built.cost)
        return HStack(spacing: Tokens.Layout.item) {
            PixelSwatch(color: Tokens.Goods.fill(built.goods))
            Text(WordsTribe.goodsName(built.goods))
                .font(Tokens.Pixel.fontMid)
                .foregroundStyle(Tokens.Pixel.ink)
                .lineLimit(1)
            ViewThatFits(in: .horizontal) {
                PixelDigits(text: text, cell: Tokens.Pixel.digitMid)
                PixelDigits(text: text, cell: Tokens.Pixel.digitSmall)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WordsTribeUI.amount(built))
    }
}

/// 蓋好的半頁最上面那一塊（照稿子的 mkDone）：左邊大圖框裡是那一棟，
/// 右邊是哪幾種物資各幾份蓋的、哪位神管（小東西沒有神那一句）。
struct PixelSheetDoneHead: View {
    var built: TribeBuilt

    var body: some View {
        HStack(spacing: Tokens.PixelSheet.tileGap) {
            PixelSheetTile(size: Tokens.PixelSheet.tileLarge, unit: Tokens.Pixel.unit) {
                PixelIcon(
                    god: built.god,
                    tier: built.tier,
                    color: built.color,
                    built: true,
                    size: Tokens.PixelSheet.tileLarge
                )
            }
            VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                Text(WordsTribeUI.madeOf(built))
                    .font(Tokens.PixelSheet.rowFont)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if built.tier >= 1 {
                    Text(WordsTribeUI.godLine(built.god))
                        .font(Tokens.PixelSheet.noteFont)
                        .foregroundStyle(Tokens.Pixel.inkSub)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
