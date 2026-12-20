import SwiftUI

/// 掛在畫面最外層一次：有新版本時從下面滑上一張可以關掉的卡，更新後第一次打開跳「新功能」頁。
/// 要顯示什麼全看 UpdateNoticeCenter；這裡只負責畫，樣式從外面給。
struct UpdateNoticeLayer: ViewModifier {
    @Environment(UpdateNoticeCenter.self) private var center
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openURL) private var openURL
    var style: UpdateNoticeStyle

    func body(content: Content) -> some View {
        content
            .overlay {
                ZStack(alignment: .bottom) {
                    if let offer = center.offer {
                        style.scrim
                            .ignoresSafeArea()
                            .onTapGesture { center.closeOffer() }
                            .accessibilityHidden(true)
                            .transition(.opacity)
                        card(offer).transition(cardTransition)
                    }
                }
                .animation(reduceMotion ? nil : style.motion, value: center.offer)
            }
            .sheet(item: whatsNewPage) { page in
                WhatsNewView(page: page, text: center.text, style: style) {
                    center.closeWhatsNew()
                }
            }
    }

    private func card(_ offer: UpdateOffer) -> some View {
        UpdateOfferCard(
            message: center.text.offerBody(appName: center.config.appName, version: offer.version),
            text: center.text,
            style: style,
            onUpdate: {
                center.closeOffer()
                openURL(offer.storeURL)
            },
            onClose: { center.closeOffer() }
        )
        .onAppear { center.offerShown() }
    }

    /// 減少動態開著：淡入淡出，不滑
    private var cardTransition: AnyTransition {
        reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity)
    }

    private var whatsNewPage: Binding<WhatsNewPage?> {
        Binding(
            get: { center.whatsNew },
            set: { next in
                if next == nil {
                    center.closeWhatsNew()
                }
            }
        )
    }
}

extension View {
    /// 在畫面最外層掛一次。環境裡要先放好 UpdateNoticeCenter。
    func updateNotice(style: UpdateNoticeStyle) -> some View {
        modifier(UpdateNoticeLayer(style: style))
    }
}

/// 「有新版本」那張卡：標題、右上關閉、一句內文、前往 App Store、之後再說。
struct UpdateOfferCard: View {
    var message: String
    var text: UpdateNoticeText
    var style: UpdateNoticeStyle
    var onUpdate: () -> Void
    var onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: style.gap) {
            HStack(spacing: style.itemGap) {
                Text(text.offerTitle)
                    .font(style.title)
                    .foregroundStyle(style.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                closeButton
            }
            Text(message)
                .font(style.body)
                .foregroundStyle(style.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: style.itemGap) {
                UpdateNoticeButton(label: text.goToStore, style: style, action: onUpdate)
                UpdateNoticeButton(label: text.later, second: true, style: style, action: onClose)
            }
        }
        .padding(style.pad)
        .background(style.surface, in: RoundedRectangle(cornerRadius: style.radius))
        .padding(style.pad)
        .accessibilityAddTraits(.isModal)
    }

    private var closeButton: some View {
        Button(action: onClose) {
            Image(systemName: "xmark")
                .font(style.button)
                .foregroundStyle(style.textSecondary)
                .frame(width: style.tapMin, height: style.tapMin)
                .contentShape(Rectangle())
        }
        .buttonStyle(UpdateNoticePress(pressedOpacity: style.pressedOpacity))
        .accessibilityLabel(text.close)
    }
}

/// 「新功能」頁：標題、版本、這一版的幾條短句，下面一顆「知道了」。
struct WhatsNewView: View {
    var page: WhatsNewPage
    var text: UpdateNoticeText
    var style: UpdateNoticeStyle
    var onClose: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: style.gap) {
                VStack(alignment: .leading, spacing: style.itemGap) {
                    Text(text.whatsNewTitle)
                        .font(style.title)
                        .foregroundStyle(style.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(text.versionLine(page.version))
                        .font(style.body)
                        .foregroundStyle(style.textSecondary)
                }
                ForEach(page.lines, id: \.self) { line in
                    HStack(alignment: .firstTextBaseline, spacing: style.itemGap) {
                        Text(verbatim: "•").foregroundStyle(style.accent)
                        Text(line)
                            .foregroundStyle(style.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .font(style.body)
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(style.pad)
            .padding(.top, style.pad)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            UpdateNoticeButton(label: text.gotIt, style: style, action: onClose)
                .padding(style.pad)
                .background(style.surface)
        }
        .background(style.surface)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

/// 滿版膠囊鈕。second＝中性底的次要鈕。
struct UpdateNoticeButton: View {
    var label: String
    var second = false
    var style: UpdateNoticeStyle
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(style.button)
                .lineLimit(1)
                .foregroundStyle(second ? style.textPrimary : style.onAccent)
                .frame(maxWidth: .infinity)
                .frame(height: style.buttonHeight)
                .background(second ? style.fill : style.accent, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(UpdateNoticePress(pressedOpacity: style.pressedOpacity))
    }
}

/// 按下去變淡一點（不縮放，所以不用管減少動態）。
struct UpdateNoticePress: ButtonStyle {
    var pressedOpacity: Double

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? pressedOpacity : 1)
    }
}
