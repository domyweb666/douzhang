import SwiftUI

/// 最新一趟下面那一行現況：接在第幾條後面、下一樣的小圖、那一句。
struct DiaryStatus {
    var index: Int
    var item: GroveItem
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
                                    god: status.item.god,
                                    tier: status.item.tier,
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

    /// 點陣日期、星期，右邊那天幾趟、換到幾份；字放大到一行放不下就改成上下排。
    /// 整條可以點：開那天的時間格。
    private var head: some View {
        let sum = WordsDiary.daySum(
            trips: day.trips,
            got: got?.total([day.key]),
            isVoidOnly: day.isVoidOnly
        )
        return Button {
            onOpen(.hours(day.key))
        } label: {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Tokens.Diary.rowGap) {
                    headDate
                    Spacer(minLength: .zero)
                    headSum(sum)
                }
                VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                    headDate
                    headSum(sum)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .multilineTextAlignment(.leading)
            .foregroundStyle(Tokens.Diary.onSoil)
            .frame(minHeight: Tokens.Shape.tapMin)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(WordsDiary.daySpoken(day.key, todayKey: todayKey, sum: sum))
        .accessibilityHint(WordsDiary.hoursHint)
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder private var headDate: some View {
        PixelDigits(text: WordsDiary.dayDigits(day.key), color: Tokens.Diary.onSoil)
        Text(WordsDiary.dayName(day.key, todayKey: todayKey))
            .font(Tokens.Diary.titleFont)
    }

    @ViewBuilder
    private func headSum(_ sum: String?) -> some View {
        if let sum {
            Text(sum)
                .font(Tokens.Diary.noteFont)
        }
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
            trip(bean)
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
        case let .sticker(names, _):
            stickers(names)
        }
    }

    /// 收下的一趟；帶回稀有的東西的，下面多一條寫是什麼
    private func trip(_ bean: Bean) -> some View {
        let gained = shares(bean)
        // 對不上帳、沒寫份數的，等級也不寫
        let sack = gained == nil ? nil : got?.sacks.byBean[Tribe.key(of: bean)]
        return VStack(alignment: .leading, spacing: .zero) {
            DiaryTripRow(bean: bean, state: state, got: gained, sack: sack, onOpen: onOpen)
            if let rare = sack?.rare {
                DiaryDeed(text: WordsSack.brought(rare)) { SackRareIcon(rare: rare) }
            }
        }
    }

    /// 這一趟帶回哪幾種、各幾份。時間軸上的那一格由 Receipt.timeline 自己做，對帳認的就是它。
    private func shares(_ bean: Bean) -> [GroveShare]? {
        guard let item = Receipt.timeline(DayRecord(beans: [bean])).first else { return nil }
        return got?.shares(item, dayKey: dayKey)
    }

    private func house(_ raise: TribeRaise, text: String) -> some View {
        DiaryDeed(text: text) {
            DiaryHouse(
                god: raise.god,
                tier: raise.tier,
                color: Machine.typeOf(state, raise.typeId).color
            )
        }
    }

    @ViewBuilder
    private func stickers(_ names: [String]) -> some View {
        let titles = names.compactMap { name in
            model.achievements.all.first { $0.id == name }?.title
        }
        if !titles.isEmpty {
            DiaryDeed(text: WordsDiary.sticker(titles)) { EmptyView() }
        }
    }
}

/// 收下的一趟：結（標籤色）、收下那一刻、標籤、在做什麼、右邊帶回什麼、開出幾級。點了開那天的收據。
struct DiaryTripRow: View {
    var bean: Bean
    var state: AppState
    /// 帶回哪幾種、各幾份；對不上帳是 nil
    var got: [GroveShare]?
    /// 開出來的那一包；沒有包的趟是 nil
    var sack: SackOpen?
    var onOpen: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let type = Machine.typeOf(state, bean.typeId)
        let time = TimeText.hhmm(bean.keptAt)
        let words = DiaryRowText(name: type.name, note: bean.doing, isDim: false)
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: .zero) {
                HStack(spacing: Tokens.Diary.laneGap) {
                    PixelSwatch(
                        color: Tokens.Tomato.fill(state.tint(of: type)),
                        size: Tokens.Diary.knot
                    )
                    PixelDigits(text: time, color: Tokens.Pixel.inkSub)
                    if typeSize.isAccessibilitySize {
                        Spacer(minLength: .zero)
                    } else {
                        words
                    }
                    gained
                }
                // 字放很大時標籤與在做什麼換到下一行，不然一個字一行
                if typeSize.isAccessibilitySize {
                    words.padding(.leading, Tokens.Diary.knot + Tokens.Diary.laneGap)
                }
            }
            // 帶回兩三種時一列很高：上下留一點，才看得出哪幾行是同一趟的
            .padding(.vertical, Tokens.Layout.tight)
            .frame(minHeight: Tokens.Shape.tapMin)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(
            WordsDiary.tripSpoken(
                time: time,
                tag: type.name,
                doing: bean.doing,
                got: got.map { WordsPixelRack.gotSpoken($0, sack: sack) }
            )
        )
        .accessibilityHint(WordsDiary.receiptHint)
    }

    @ViewBuilder private var gained: some View {
        if let got {
            PixelRackGoods(shares: got)
            if let sack {
                SackGradeMark(grade: sack.grade)
            }
        }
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
