import SwiftUI

/// 休息畫面那張卡：剛收下的這趟換到什麼物資（第一趟是部落點起營火），點了開整頁部落去蓋。
/// 技術多給的寫在同一句的括號裡；這趟順便到了新時代，下面多一行。
/// 剛進休息時小圖彈出來；從別頁回來、減少動態時直接是好的樣子。
/// 部落在設定裡關掉就整張不畫。內容是 TribeDesk 算好的，這裡不掃紀錄。
struct TribeGainCard: View {
    var run: RestRun
    var onOpen: () -> Void
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var risen = false

    var body: some View {
        ZStack {
            if let book, book.isOn, let shot = desk?.snapshot {
                card(shot.lastGain)
            }
        }
        .frame(maxWidth: .infinity)
        .task { await rise() }
    }

    /// 最後那趟的標籤被刪掉時沒有換到什麼好講，卡片只剩「去部落」。
    private func card(_ gain: TribeGain?) -> some View {
        Button(action: onOpen) {
            HStack(spacing: Tokens.Layout.group) {
                if let gain {
                    picture(gain)
                }
                VStack(alignment: .leading, spacing: Tokens.Layout.item) {
                    if let gain {
                        lines(gain)
                    }
                    Text(WordsTribeUI.goTribe)
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(Tokens.Colors.accentText)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .modifier(TribeCardLook())
            .contentShape(RoundedRectangle(cornerRadius: Tokens.Shape.radiusCard))
        }
        .buttonStyle(PressStyle())
        // 字再放大，圈和時間就沒有位子了
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    @ViewBuilder
    private func lines(_ gain: TribeGain) -> some View {
        Text(WordsTribeUI.gain(gain))
            .font(Tokens.Fonts.bodyStrong)
            .foregroundStyle(Tokens.Colors.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
        if let era = gain.era {
            Text(WordsTribeUI.eraOpened(era))
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// 第一趟是營火；其他是那種物資蓋得出來的小東西（石頭是石堆、穀子是麥田）。
    private func picture(_ gain: TribeGain) -> some View {
        ZStack {
            if gain.isFirst {
                PixelFire(size: Tokens.TribePage.icon)
            } else {
                PixelIcon(
                    god: TribeRule.god(gain.typeId),
                    tier: 0,
                    color: gain.color,
                    built: true,
                    size: Tokens.TribePage.icon
                )
            }
        }
        .scaleEffect(risen ? 1 : Tokens.Motion.celebrateFrom, anchor: .bottom)
        .opacity(risen ? 1 : 0)
    }

    /// 等換頁停穩再彈，才看得到。
    private func rise() async {
        let age = TimeText.nowMillis() - run.restStart
        guard !reduceMotion, age < Tokens.TribePage.gainWindowMs else {
            risen = true
            return
        }
        try? await Task.sleep(for: .seconds(Tokens.Motion.pageSettle))
        withAnimation(Tokens.Motion.celebrate) {
            risen = true
        }
    }
}
