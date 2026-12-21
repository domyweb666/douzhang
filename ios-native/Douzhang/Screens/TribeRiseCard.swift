import SwiftUI

/// 休息畫面那張卡：剛收下的這顆讓房子長高了一點，點了去村子。第一顆是村民點起營火。
/// 剛進休息時房子從收下前的高度長上來；從別頁回來、減少動態時直接是長好的樣子。
/// 村子在設定裡關掉就整張不畫。要掃整份紀錄，只在紀錄變了時算，不在每次重畫時算。
struct TribeRiseCard: View {
    var run: RestRun
    var onOpen: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step: TribeStep?
    /// 進休息時各條線蓋了幾棟：休息中去村子蓋好一棟，這張卡講的還是那一棟
    @State private var builtBefore: [String: Int]?
    @State private var risen = false

    var body: some View {
        ZStack {
            if let step, let book, book.isOn {
                card(step, raised: (book.built[step.line.id] ?? 0) > step.line.built)
            }
        }
        .frame(maxWidth: .infinity)
        .onChange(of: model.state.days, initial: true) { _, _ in refresh() }
        .task { await rise() }
    }

    private func card(_ step: TribeStep, raised: Bool) -> some View {
        Button(action: onOpen) {
            HStack(spacing: Tokens.Layout.group) {
                picture(step)
                VStack(alignment: .leading, spacing: Tokens.Layout.item) {
                    Text(WordsTribeUI.rise(step, raised: raised))
                        .font(Tokens.Fonts.bodyStrong)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                    if step.isFirst {
                        Text(WordsTribeUI.fireWhy)
                            .font(Tokens.Fonts.sub)
                            .foregroundStyle(Tokens.Colors.textSecondary)
                    } else if step.line.next != .done {
                        TribeBar(share: share(step), color: step.line.color)
                    }
                    Text(WordsTribeUI.goVillage)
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
    private func picture(_ step: TribeStep) -> some View {
        if step.isFirst {
            PixelFire(size: Tokens.TribePage.icon)
                .scaleEffect(risen ? 1 : Tokens.Motion.celebrateFrom, anchor: .bottom)
                .opacity(risen ? 1 : 0)
        } else {
            PixelRise(line: step.line, share: share(step), size: Tokens.TribePage.icon)
        }
    }

    private func share(_ step: TribeStep) -> Double {
        risen ? step.line.share : step.shareBefore
    }

    private func refresh() {
        let built = builtBefore ?? book?.built ?? [:]
        builtBefore = built
        step = Tribe.lastStep(model.state, built: built)
    }

    /// 等換頁停穩再長，才看得到。
    private func rise() async {
        let age = TimeText.nowMillis() - run.restStart
        guard !reduceMotion, age < Tokens.TribePage.riseWindowMs else {
            risen = true
            return
        }
        try? await Task.sleep(for: .seconds(Tokens.Motion.pageSettle))
        withAnimation(Tokens.Motion.celebrate) {
            risen = true
        }
    }
}
