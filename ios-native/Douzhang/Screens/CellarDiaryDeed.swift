import SwiftUI

/// 部落的事：中階紙的小條，小圖加一句。沒有現成小圖的（時代、學會、貼紙）只放字。
struct DiaryDeed<Icon: View>: View {
    var text: String
    @ViewBuilder var icon: Icon

    var body: some View {
        HStack(spacing: Tokens.Diary.deedGap) {
            icon
            Text(text)
                .font(Tokens.Diary.deedFont)
                .foregroundStyle(Tokens.Pixel.ink)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Tokens.Diary.deedPad)
        .padding(.vertical, Tokens.Diary.deedPadV)
        .frame(minHeight: Tokens.Diary.deedTall)
        .background(Tokens.Pixel.parch)
        .padding(Tokens.Pixel.unitSmall)
        .background(Tokens.Pixel.parchLo)
        .padding(.leading, Tokens.Diary.lane + Tokens.Diary.laneGap)
        .padding(.top, Tokens.Diary.deedTop)
        .padding(.bottom, Tokens.Diary.deedBottom)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}

/// 那一棟（或小東西）的小圖。
struct DiaryHouse: View {
    var god: TribeGod
    var tier: Int
    var color: TomatoColor

    var body: some View {
        PixelIcon(god: god, tier: tier, color: color, built: true, size: Tokens.Diary.deedIcon)
    }
}
