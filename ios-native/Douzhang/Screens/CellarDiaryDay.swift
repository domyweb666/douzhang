import SwiftUI

/// 最新一趟下面那一行現況：接在第幾條後面、下一棟的小圖、那一句。
struct DiaryStatus {
    var index: Int
    var goal: TribeGoal
    var color: TomatoColor
    var text: String
}

/// 日記的一天：土色底上的標頭，下面一張紙，裡面一條繩，一件事一個結。
struct CellarDiaryDay: View {
    var day: DiaryDay
    var state: AppState
    var todayKey: String
    /// 每一趟換到幾份；nil（部落關掉、對不上帳）就整句不寫
    var got: PixelRackGot?
    var status: DiaryStatus?
    var onOpen: (DiaryOpen) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: .zero) {
            head
            PixelPanel {
                VStack(alignment: .leading, spacing: .zero) {
                    // 一天裡的事只會照時刻排好一次，位置就是它的編號
                    ForEach(Array(day.knots.enumerated()), id: \.offset) { item in
                        DiaryKnotRow(
                            knot: item.element,
                            dayKey: day.key,
                            state: state,
                            got: got,
                            onOpen: { onOpen(.receipt(day.key)) }
                        )
                        if let status, status.index == item.offset {
                            DiaryDeed(text: status.text) {
                                DiaryHouse(
                                    god: status.goal.god,
                                    tier: status.goal.tier,
                                    color: status.color
                                )
                            }
                        }
                    }
                }
                .background(alignment: .leading) { rope }
                .padding(.vertical, Tokens.Diary.ropePad)
            }
        }
    }

    /// 左邊那條繩：從第一個結的上面拉到最後一個結的下面。
    private var rope: some View {
        Tokens.Pixel.inkSub
            .frame(width: Tokens.Diary.ropeWide)
            .frame(width: Tokens.Diary.lane)
            .accessibilityHidden(true)
    }

    /// 點陣日期、星期，右邊那天幾趟、換到幾份。整條可以點：開那天的時間格。
    private var head: some View {
        let sum = WordsDiary.daySum(
            trips: day.trips,
            got: got?.total([day.key]),
            isVoidOnly: day.isVoidOnly
        )
        return Button {
            onOpen(.hours(day.key))
        } label: {
            HStack(spacing: Tokens.Diary.rowGap) {
                PixelDigits(text: WordsDiary.dayDigits(day.key), color: Tokens.Diary.onSoil)
                Text(WordsDiary.dayName(day.key, todayKey: todayKey))
                    .font(Tokens.Diary.titleFont)
                Spacer(minLength: .zero)
                if let sum {
                    Text(sum)
                        .font(Tokens.Diary.noteFont)
                        .multilineTextAlignment(.trailing)
                }
            }
            .foregroundStyle(Tokens.Diary.onSoil)
            .frame(minHeight: Tokens.Shape.tapMin)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(WordsDiary.daySpoken(day.key, todayKey: todayKey, sum: sum))
        .accessibilityHint(WordsDiary.hoursHint)
        .accessibilityAddTraits(.isHeader)
    }
}

/// 繩上的一條：專注與作廢有結、有時刻；部落的事是一張小條，沒有結。
struct DiaryKnotRow: View {
    var knot: DiaryKnot
    var dayKey: String
    var state: AppState
    var got: PixelRackGot?
    var onOpen: () -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        switch knot {
        case let .trip(bean):
            DiaryTripRow(bean: bean, state: state, amount: amount(bean), onOpen: onOpen)
        case let .voided(entry):
            DiaryVoidRow(entry: entry, state: state)
        case let .built(raise):
            house(raise, text: WordsTribe.history(.built(raise)))
        case let .started(raise):
            house(raise, text: WordsDiary.started(raise))
        case let .era(era, time):
            DiaryDeed(text: WordsTribe.history(.era(era, time: time))) { EmptyView() }
        case let .learned(key, _):
            DiaryDeed(text: WordsDiary.learned(key)) { EmptyView() }
        case let .sticker(name, _):
            sticker(name)
        }
    }

    /// 這一趟換到幾份。時間軸上的那一格由 Receipt.timeline 自己做，對帳認的就是它。
    private func amount(_ bean: Bean) -> Int? {
        guard let item = Receipt.timeline(DayRecord(beans: [bean])).first else { return nil }
        return got?.amount(item, dayKey: dayKey)
    }

    /// 物資做的東西（craft）沒有自己那條線的圖，只放字。
    private func house(_ raise: TribeRaise, text: String) -> some View {
        DiaryDeed(text: text) {
            if raise.craft == nil {
                DiaryHouse(
                    god: raise.god,
                    tier: raise.tier,
                    color: Machine.typeOf(state, raise.typeId).color
                )
            }
        }
    }

    @ViewBuilder
    private func sticker(_ name: String) -> some View {
        if let item = model.achievements.all.first(where: { $0.id == name }) {
            DiaryDeed(text: WordsDiary.sticker(item.title)) { EmptyView() }
        }
    }
}

/// 收下的一趟：結（標籤色）、收下那一刻、標籤、在做什麼、右邊換到幾份。點了開那天的收據。
struct DiaryTripRow: View {
    var bean: Bean
    var state: AppState
    var amount: Int?
    var onOpen: () -> Void

    var body: some View {
        let type = Machine.typeOf(state, bean.typeId)
        let goods = TribeRule.goods(TribeRule.god(Tribe.owner(state, bean).id))
        let time = TimeText.hhmm(bean.keptAt)
        Button(action: onOpen) {
            HStack(spacing: Tokens.Diary.laneGap) {
                PixelSwatch(
                    color: Tokens.Tomato.fill(state.tint(of: type)),
                    size: Tokens.Diary.knot
                )
                PixelDigits(text: time, color: Tokens.Pixel.inkSub)
                DiaryRowText(name: type.name, note: bean.doing, isDim: false)
                if let amount {
                    HStack(alignment: .lastTextBaseline, spacing: Tokens.Diary.goodsGap) {
                        PixelDigits(text: WordsDiary.more(amount))
                        Text(WordsTribe.goodsName(goods))
                            .font(Tokens.Diary.noteFont)
                            .foregroundStyle(Tokens.Pixel.ink)
                    }
                    .fixedSize()
                }
            }
            .frame(minHeight: Tokens.Shape.tapMin)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(
            WordsDiary.tripSpoken(
                time: time,
                tag: type.name,
                doing: bean.doing,
                got: amount.map { WordsPixelRack.gotSpoken(goods: goods, amount: $0) }
            )
        )
        .accessibilityHint(WordsDiary.receiptHint)
    }
}

/// 作廢的一趟：空心的結，寫停在第幾分鐘與原因（原本的字）。只是標示，不收點擊。
struct DiaryVoidRow: View {
    var entry: VoidEntry
    var state: AppState

    var body: some View {
        let name = Machine.typeOf(state, entry.typeId).name
        let time = TimeText.hhmm(entry.voidedAt)
        let line = Words.voidLine(
            minute: entry.minute,
            reason: entry.reason,
            text: entry.text,
            doing: entry.doing
        )
        HStack(spacing: Tokens.Diary.laneGap) {
            PixelSwatch(color: Tokens.Pixel.parchHi, size: Tokens.Diary.knot)
            PixelDigits(text: time, color: Tokens.Pixel.inkSub)
            DiaryRowText(name: name, note: line, isDim: true)
        }
        .frame(minHeight: Tokens.Shape.tapMin)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            WordsDiary.tripSpoken(time: time, tag: name, doing: line, got: nil)
        )
    }
}

/// 一列中間的字：標籤名後面接一句小字；一行放不下，小字換到下一行。
struct DiaryRowText: View {
    var name: String
    var note: String
    /// 作廢那一列連標籤名都用次要的字色
    var isDim: Bool

    var body: some View {
        let title = Text(name)
            .font(Tokens.Diary.nameFont)
            .foregroundStyle(isDim ? Tokens.Pixel.inkSub : Tokens.Pixel.ink)
        let tail = Text(note)
            .font(Tokens.Diary.doingFont)
            .foregroundStyle(Tokens.Pixel.inkSub)
        Group {
            if note.isEmpty {
                title
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: Tokens.Diary.rowGap) {
                        title.lineLimit(1)
                        tail.lineLimit(1)
                    }
                    VStack(alignment: .leading, spacing: .zero) {
                        title
                        tail.fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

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
