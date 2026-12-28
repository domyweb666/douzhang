import SwiftUI

/// 休息天空那一塊（介面改版 DD2）：跟待機同一個場景，最上面讓出牌子那一排，物資條，
/// 「休息」兩個字、點陣的大時間、這趟換到什麼那一行、下一樣還差幾份那一顆（HomeGoalSlot，
/// 跟待機同一個位置）。「回來了」在土層（HomeScreen 掛的）。
/// 原本那張卡（TribeGainCard）首頁不再用：換到什麼寫成那一行，點了一樣開整頁部落；
/// 點後面的部落也是開整頁部落（HomeScreen）。新手第一樣蓋好，那一行換成蓋好了什麼。部落關掉時那一行只標這一趟是哪個標籤。
struct HomeRest: View {
    var run: RestRun
    /// 開整頁部落
    var onTribe: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?

    var body: some View {
        // 下一樣那一顆算的是下一趟：待機選著的標籤與長度，回到待機時那一顆不會換字
        let next = Machine.typeOf(model.state, model.state.settings.typeId)
        VStack(spacing: .zero) {
            HomePlateRoom()
            HomeStockSlot()
            // 是不是休息由下面的大時間念
            Text(run.long ? Words.restLongRow : Words.rest)
                .font(Tokens.Fonts.bodyStrong)
                .foregroundStyle(Tokens.Pixel.inkSub)
                .frame(minHeight: Tokens.Shape.tapMin)
                .padding(.top, Tokens.PixelHome.labelGap)
                .accessibilityHidden(true)
                .turns(.words)
            HomeRestClock(run: run)
                .padding(.top, Tokens.PixelHome.clockGap)
                .turns(.words)
            foot(next)
                .turns(.words)
        }
    }

    /// 大時間下面那兩樣。這趟順便到了新時代、多一行字的時候，天空那一塊照沒有那一行的時候算高：
    /// 字放大時多一行會把地平線往下推，按「回來了」又彈回去。多出來的往下疊到佈景前面。
    @ViewBuilder private func foot(_ next: TagType) -> some View {
        if hasNote {
            footLines(next, showsNote: false)
                .hidden()
                .accessibilityHidden(true)
                .overlay(alignment: .top) {
                    footLines(next, showsNote: true)
                        .fixedSize(horizontal: false, vertical: true)
                }
        } else {
            footLines(next, showsNote: false)
        }
    }

    /// 真的會多一行：部落開著、最後那趟到了新時代，而且那一行沒有換成「蓋好了什麼」
    private var hasNote: Bool {
        guard book?.isOn == true, let desk else { return false }
        return desk.shownBuilt == nil && desk.snapshot?.lastGain?.era != nil
    }

    private func footLines(_ next: TagType, showsNote: Bool) -> some View {
        VStack(spacing: .zero) {
            line(showsNote: showsNote)
                .frame(minHeight: Tokens.Shape.tapMin)
                .padding(.top, Tokens.PixelHome.clockGap)
            HomeGoalSlot(type: next, len: model.idleLen(next))
        }
    }

    @ViewBuilder private func line(showsNote: Bool) -> some View {
        if let book, book.isOn {
            if let shot = desk?.snapshot {
                Button(action: onTribe) {
                    gained(shot.lastGain, showsNote: showsNote)
                        // 正在開包：這一行寫著等級，等那一層收掉才看得到
                        .opacity(isOpening ? 0 : 1)
                        .animation(Tokens.Motion.transition, value: isOpening)
                        .modifier(HomeEraCovered())
                        .frame(minHeight: Tokens.Shape.tapMin)
                        .contentShape(Rectangle())
                }
                .buttonStyle(FadeStyle())
                .modifier(HomeSackSpoken(gain: desk?.shownBuilt == nil ? shot.lastGain : nil))
                .accessibilityHint(WordsTribeUI.goTribe)
            }
        } else {
            let type = Machine.typeOf(model.state, run.typeId)
            HomeLine(
                color: Tokens.Tomato.fill(model.state.tint(of: type)),
                text: Words.tagLabel(type)
            )
        }
    }

    private var isOpening: Bool {
        desk?.sack != nil
    }

    /// 最後那趟的標籤被刪掉時沒有換到什麼好講，只剩「去部落」。這趟順便到了新時代，下面多一行；
    /// 正在演換時代的話，那一行等布條收掉才看得到。
    private func gained(_ gain: TribeGain?, showsNote: Bool) -> some View {
        VStack(spacing: Tokens.Layout.tight) {
            if let built = desk?.shownBuilt {
                HomeLine(
                    color: Tokens.Tomato.fill(built.color),
                    text: WordsTribeGuide.built(built)
                )
            } else if let gain {
                HomeLine(color: Tokens.Tomato.fill(gain.color), text: WordsTribeUI.gain(gain))
                if showsNote, let era = gain.era {
                    // 正在換時代時先佔著位子、看不到：到時候才多一行，上面那行字會跳。
                    // 全透明，不留最淡那一點：這行字佔著十幾秒，看得出影子就先破梗了
                    let shows = desk?.epoch.play?.showsNote ?? true
                    HomeNote(text: WordsTribeUI.eraOpened(era))
                        .opacity(shows ? 1 : 0)
                        .accessibilityHidden(!shows)
                }
            } else {
                HomeLine(color: nil, text: WordsTribeUI.goTribe)
            }
        }
    }
}

/// 休息的大時間：點陣數字，倒數休息。「我自己決定」的休息沒有終點，時間往上數。
/// 看資料不看設定：休息中改設定也不會卡住。時鐘自己讀，理由同 HomeFocusClock。
struct HomeRestClock: View {
    var run: RestRun
    @Environment(AppModel.self) private var model

    private var time: String {
        guard let endAt = run.endAt else { return TimeText.mmss(model.now - run.restStart) }
        return TimeText.mmss(endAt - model.now)
    }

    var body: some View {
        PixelDigits(text: time, cell: Tokens.Pixel.digitBig)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(run.long ? Words.restLongRow : Words.rest)
            .accessibilityValue(time)
    }
}
