import SwiftUI

/// 完整版的整頁（付費頁）：上面的聚焦預覽與那幾樣可捲，下面決定的那一塊固定。
/// 從設定頁（「完整版」那一列，或點了還沒買的那兩列）、週報那一列進來，付完或關掉都回到原本那裡；
/// 關閉鍵一打開就在。
/// 做到一半不出現：開著的時候下一顆自己開始了，就收起來（什麼時候收由 FullCue 決定）。
struct FullScreen: View {
    @Binding var note: FullNote?
    var onClose: () -> Void

    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var shop

    var body: some View {
        GeometryReader { proxy in
            let isShort = proxy.size.height < Tokens.Full.shortPage
            let width = max(0, proxy.size.width - Tokens.Layout.screenMargin * 2)
            VStack(spacing: .zero) {
                Button(Words.close, action: onClose)
                    .buttonStyle(PixelTextStyle())
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Tokens.Layout.screenMargin)
                ScrollView {
                    offered(isShort: isShort, width: width)
                }
                .scrollBounceBehavior(.basedOnSize)
                .defaultScrollAnchor(LaunchOptions.opensFullEnd ? .bottom : nil)
                FullOfferBlock(note: $note, onClose: onClose)
                    // 沒有 Home 指示條的矮手機，安全區到底，自己留一點
                    .padding(.bottom, isShort ? Tokens.Layout.group : .zero)
                    // 決定的那一塊是亮階的紙，上緣一條線，一路鋪進底部安全區
                    .background(offerBack.ignoresSafeArea(edges: .bottom))
                    // 先給它要的高，上面的清單讓位：字放到最大也看得到價格
                    .layoutPriority(1)
            }
            // 讀屏兩指搓跟「關閉」同一條路，付款中也一樣能關
            .accessibilityAction(.escape, onClose)
        }
        .background(Tokens.Pixel.parch.ignoresSafeArea())
        // 退款（變成沒買）也要再讀：買過的人一打開時沒有讀
        .onChange(of: shop.status, initial: true) { _, status in
            if status != .owned {
                Task { await shop.loadPrice() }
            }
        }
        .onChange(of: FullCue(isFocusing: model.phase == .focus, note: note)) { last, now in
            if now.closes(after: last, isBusy: shop.isBusy) {
                onClose()
            }
        }
    }

    private var offerBack: some View {
        PixelSlab(fill: Tokens.Pixel.parchHi, glint: Tokens.Pixel.parchHi)
    }

    private func offered(isShort: Bool, width: CGFloat) -> some View {
        let part = isShort ? Tokens.Full.previewShort : Tokens.Full.preview
        let gap = isShort ? Tokens.Layout.group : Tokens.Layout.section
        return VStack(alignment: .leading, spacing: .zero) {
            Text(Words.fullName)
                .font(Tokens.Fonts.title.weight(.heavy))
                .foregroundStyle(Tokens.Pixel.ink)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, isShort ? .zero : Tokens.Layout.item)
            FullPreview(width: width, height: width * part)
                .padding(.top, gap)
            VStack(alignment: .leading, spacing: Tokens.Layout.group) {
                item(Words.zenEnter, Words.fullZenNote)
                item(Words.cloudRow, Words.fullCloudNote)
                item(Words.shieldRow, Words.fullShieldNote)
                item(Words.fullWatch, Words.fullWatchNote)
                item(Words.fullWeekly, Words.fullWeeklyNote)
                item(Words.calendarRow, Words.fullCalendarNote)
                item(Words.tableRow, Words.fullTableNote)
                item(Words.fullThemes, Words.fullThemesNote)
                item(Words.fullLater, Words.fullLaterNote)
            }
            .padding(.top, gap)
            .padding(.bottom, Tokens.Layout.group)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Tokens.Layout.screenMargin)
    }

    /// 清單裡的一樣：前面一個像素勾（細線的小框），名字、下面一句說明。
    private func item(_ name: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: Tokens.Layout.group) {
            PixelSettingsGlyphView(kind: .check)
                .foregroundStyle(Tokens.Pixel.ink)
                .frame(width: Tokens.PixelSettings.checkBox, height: Tokens.PixelSettings.checkBox)
                .pixelFrame(fill: Tokens.Pixel.parchHi, unit: Tokens.Pixel.unitSmall)
            VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                Text(name)
                    .font(Tokens.PixelSettings.rowFont)
                    .foregroundStyle(Tokens.Pixel.ink)
                Text(detail)
                    .font(Tokens.PixelSettings.noteFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
