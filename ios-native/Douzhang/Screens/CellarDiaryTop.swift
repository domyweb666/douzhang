import SwiftUI

/// 日記最上面那張：左邊時代、一共專注多久、離下一個時代還多久（還沒點起火就只寫時代），
/// 右邊「貼紙 8/17」，點了開所有成就。部落關掉只剩貼紙，靠左。
struct CellarDiaryTop: View {
    var shot: TribeSnapshot?

    var body: some View {
        PixelPanel {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Tokens.Layout.group) {
                    if shot != nil {
                        total
                        Spacer(minLength: .zero)
                    }
                    DiaryStickerButton()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                    total
                    DiaryStickerButton()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, Tokens.Diary.topPad)
        }
    }

    @ViewBuilder private var total: some View {
        if let shot {
            VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                Text(WordsTribe.eraName(shot.era))
                    .font(Tokens.Diary.titleFont)
                    .foregroundStyle(Tokens.Pixel.ink)
                if shot.hasFire {
                    Text(WordsTribeUI.total(hours: shot.totalHours))
                        .font(Tokens.Diary.noteFont)
                        .foregroundStyle(Tokens.Pixel.ink)
                    Text(ahead(shot))
                        .font(Tokens.Diary.noteFont)
                        .foregroundStyle(Tokens.Pixel.inkSub)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// 跟原本日記那張卡（TribeTotalCard）同一句：已經是最後一個時代就寫中性的那一句。
    private func ahead(_ shot: TribeSnapshot) -> String {
        guard let next = shot.era.next, let hours = shot.hoursToNextEra else {
            return WordsTribe.eraLast
        }
        return WordsTribe.eraAhead(next, hours: hours)
    }
}

/// 「貼紙 8/17」：開所有成就那張半頁（掛在最外層，跟成就橫幅開的是同一張）。
struct DiaryStickerButton: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let got = model.achievements.count
        let total = model.achievements.total
        Button {
            model.allAchievementsOpen = true
        } label: {
            HStack(spacing: Tokens.Layout.item) {
                Text(WordsDiary.stickers)
                    .font(Tokens.Diary.nameFont)
                PixelDigits(text: WordsDiary.stickerCount(got, of: total))
                PixelGlyphView(kind: .forward, size: Tokens.PixelHome.glyphSmall)
            }
            .foregroundStyle(Tokens.Pixel.ink)
            .frame(minHeight: Tokens.Shape.tapMin)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(WordsDiary.stickerSpoken(got, of: total))
        .task { await openForShot() }
    }

    /// 開發版截圖走查：排版好了再開所有成就，跟點這一顆同一條路。
    private func openForShot() async {
        guard LaunchOptions.opensAchievements else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs * 2))
        model.allAchievementsOpen = true
    }
}

/// 「12 月，這一週」：七格，每格星期、日期、往上疊的色塊（一趟一塊，標籤的顏色；作廢不畫）。
/// 今天那格一圈主色。點一格捲到那一天；標題右邊「整個月」換到一個月的格子（CellarMonth）。
struct CellarDiaryWeek: View {
    var state: AppState
    var todayKey: String
    var onMonth: () -> Void
    var onPick: (String) -> Void

    var body: some View {
        let cells = DiaryWeek.cells(state, todayKey: todayKey)
        let tall = max(Tokens.Diary.blockLeast, DiaryWeek.tallest(cells))
        PixelPanel {
            VStack(alignment: .leading, spacing: Tokens.Diary.weekTop) {
                // 一行放不下（字放大）：「整個月」換到下一行
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Tokens.Diary.rowGap) {
                        title
                        Spacer(minLength: .zero)
                        month
                    }
                    VStack(alignment: .leading, spacing: .zero) {
                        title
                        month
                    }
                }
                HStack(alignment: .top, spacing: Tokens.Diary.cellGap) {
                    ForEach(cells) { cell in
                        Button {
                            onPick(cell.key)
                        } label: {
                            DiaryWeekFace(cell: cell, state: state, tall: tall)
                        }
                        .buttonStyle(FadeStyle())
                        .accessibilityLabel(WordsDiary.cellSpoken(cell))
                    }
                }
                // 七格一排：字再放大一格就放不下日期，到這一級為止
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            }
            .padding(.vertical, Tokens.Diary.weekPad)
        }
    }

    private var title: some View {
        Text(WordsDiary.weekTitle(todayKey))
            .font(Tokens.Diary.titleFont)
            .foregroundStyle(Tokens.Pixel.ink)
            .accessibilityAddTraits(.isHeader)
    }

    private var month: some View {
        DiaryHop(action: onMonth) {
            Text(WordsDiary.wholeMonth)
            PixelGlyphView(kind: .forward, size: Tokens.PixelHome.glyphSmall)
        }
    }
}

/// 日記裡換一種看法的小牌子（「整個月」「回這一週」）：細線的框，畫得比手指矮，按得到的範圍補到夠高。
struct DiaryHop<Label: View>: View {
    var action: () -> Void
    @ViewBuilder var label: Label

    var body: some View {
        Button(action: action) {
            HStack(spacing: Tokens.Diary.monthGap) { label }
                .font(Tokens.Diary.hopFont)
                .foregroundStyle(Tokens.Pixel.ink)
                .lineLimit(1)
                .padding(.horizontal, Tokens.Diary.hopPad)
                .frame(minHeight: Tokens.Diary.hopTall)
                .pixelFrame(fill: Tokens.Pixel.parch, unit: Tokens.Pixel.unitSmall)
                .frame(minHeight: Tokens.Shape.tapMin)
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
    }
}

/// 這一週的一格。
struct DiaryWeekFace: View {
    var cell: DiaryWeekCell
    var state: AppState
    /// 這一週疊得最高的那格有幾塊：七格留一樣高
    var tall: Int

    var body: some View {
        VStack(spacing: Tokens.Diary.cellGap) {
            Text(Words.weekdayShort[cell.weekday])
                .font(Tokens.Diary.noteFont)
                .foregroundStyle(Tokens.Pixel.inkSub)
            PixelDigits(text: String(DayKeys.dateOf(cell.key).map(dayNumber) ?? 1))
            VStack(spacing: Tokens.Diary.blockLap) {
                ForEach(Array(cell.blocks.enumerated()).reversed(), id: \.offset) { item in
                    DiaryBlock(fill: Tokens.Tomato.fill(state.tint(typeId: item.element)))
                }
            }
            .frame(height: room, alignment: .bottom)
            if cell.more > 0 {
                Text(WordsDiary.more(cell.more))
                    .font(Tokens.Diary.noteFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
            }
        }
        .padding(.vertical, Tokens.Diary.cellPad)
        .frame(maxWidth: .infinity)
        .background {
            if cell.isToday {
                Tokens.Pixel.parch
            }
        }
        .overlay {
            if cell.isToday {
                PixelFrameShape(unit: Tokens.Pixel.unitSmall)
                    .strokeBorder(Tokens.Pixel.main, lineWidth: Tokens.Pixel.unitSmall)
            }
        }
        .contentShape(Rectangle())
    }

    /// 疊滿 tall 塊有多高：上下兩塊共用一條線，最下面多一條
    private var room: CGFloat {
        let each = Tokens.Diary.blockTall + Tokens.Pixel.unitSmall
        return CGFloat(tall) * each + Tokens.Pixel.unitSmall
    }

    private func dayNumber(_ date: Date) -> Int {
        Store.localCalendar().component(.day, from: date)
    }
}

/// 一塊：標籤的顏色加一圈細線（跟 PixelSwatch 同一種，只是扁的）。裝飾，讀屏略過。
struct DiaryBlock: View {
    var fill: Color
    var wide = Tokens.Diary.blockWide
    var tall = Tokens.Diary.blockTall

    var body: some View {
        fill
            .frame(width: wide, height: tall)
            .padding(Tokens.Pixel.unitSmall)
            .background(Tokens.Pixel.line)
            .accessibilityHidden(true)
    }
}
