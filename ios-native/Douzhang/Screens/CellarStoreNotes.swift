import SwiftUI

/// 倉庫第三張「神諭」：上一個完整的週，不跟上面的週／月走。上週不到 5 趟只有一句（算的那邊決定）。
/// 還沒看過的那一週右上有「新的」：捲到整張都看得到才記成看過，牌子留到離開倉庫為止。
struct StoreOracle: View {
    var oracle: TribeOracle
    @Environment(TribeBook.self) private var book: TribeBook?
    @State private var isNew = false

    var body: some View {
        StoreCard(title: WordsTribeUI.oracleTitle, isFresh: isNew) {
            VStack(alignment: .leading, spacing: Tokens.Store.lineGap) {
                Text(WordsTribe.oracleWeek(oracle))
                    .font(Tokens.Store.smallFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                ForEach(WordsTribe.oracleLines(oracle), id: \.self) { line in
                    Text(line)
                        .font(Tokens.Store.bodyFont)
                        .foregroundStyle(Tokens.Pixel.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.top, Tokens.Store.lineGap)
            .accessibilityElement(children: .combine)
        }
        .onAppear { isNew = book?.isOracleNew(oracle) == true }
        // 倉庫是一整條一起排版的，這張還在螢幕外面也會 onAppear：要看它的下緣捲進來了沒
        .onGeometryChange(for: Bool.self) { proxy in
            let room = proxy.bounds(of: .scrollView(axis: .vertical))
            return room.map { $0.maxY >= proxy.size.height } ?? false
        } action: { inSight in
            if inSight, let book, book.isOracleNew(oracle) {
                book.markOracleSeen(oracle.weekKey)
            }
        }
    }
}

/// 倉庫第四張「這兩週記了什麼、作廢的原因」：上面是出沒中的精怪，下面是最近兩週記的每一筆。
/// 兩邊都沒有就整張不放；部落關掉時 spirits 是空的，只剩下面那一半。
struct StoreJots: View {
    var state: AppState
    var spirits: [TribeSpirit]
    @Environment(TribeBook.self) private var book: TribeBook?
    /// 開著哪一張建議卡
    @State private var advice: TribeSpirit?

    var body: some View {
        let shown = spirits.filter { $0.learned || $0.count >= 1 }
        let tally = Insights.jotTally(state, now: TimeText.nowMillis())
        if !shown.isEmpty || !tally.items.isEmpty {
            StoreCard(title: Words.jotTitle) {
                VStack(alignment: .leading, spacing: Tokens.Store.titleGap) {
                    ForEach(shown) { spirit in
                        StoreSpiritRow(
                            spirit: spirit,
                            isNew: book?.hasSeenCard(spirit.kind) == false,
                            onOpen: { open(spirit) }
                        )
                    }
                    if !shown.isEmpty, !tally.items.isEmpty {
                        PixelDivider()
                    }
                    facts(tally)
                    ForEach(Array(tally.items.enumerated()), id: \.offset) { entry in
                        let item = entry.element
                        JotRow(item: item, name: Machine.typeOf(state, item.typeId).name)
                    }
                }
                .padding(.top, Tokens.Store.titleGap)
            }
            .sheet(item: $advice) { spirit in
                TribeAdvice(kind: spirit.kind)
            }
        }
    }

    @ViewBuilder
    private func facts(_ tally: JotTally) -> some View {
        if tally.jots > 0 {
            StatsFact(text: Words.jotSum(tally))
        }
        if tally.voids > 0 {
            StatsFact(text: Words.voidSum(tally))
        }
    }

    private func open(_ spirit: TribeSpirit) {
        advice = spirit
        book?.markCardSeen(spirit.kind)
    }
}

/// 一隻精怪：小圖、名字、「冒出念頭・撐過 3／10 次」。滿了之後換成學會的儀式，點了看建議。
struct StoreSpiritRow: View {
    var spirit: TribeSpirit
    /// 建議卡還沒打開看過
    var isNew: Bool
    var onOpen: () -> Void

    var body: some View {
        if spirit.learned {
            Button(action: onOpen) {
                HStack(spacing: Tokens.Store.spiritGap) {
                    line(WordsTribe.ritualLearned(spirit.kind), WordsTribeUI.cardOpen)
                    if isNew {
                        TribeNewTag()
                    }
                    PixelGlyphView(kind: .forward, size: Tokens.PixelHome.glyphSmall)
                        .foregroundStyle(Tokens.Pixel.inkSub)
                }
                .frame(minHeight: Tokens.Shape.tapMin)
                .contentShape(Rectangle())
            }
            .buttonStyle(FadeStyle())
            .accessibilityLabel(WordsTribe.ritualLearned(spirit.kind))
            .accessibilityValue(isNew ? WordsTribeUI.fresh : "")
            .accessibilityHint(WordsTribeUI.cardOpen)
        } else {
            line(WordsTribe.spiritName(spirit.kind), WordsTribeUI.spiritLine(spirit))
                .frame(minHeight: Tokens.Store.spiritTall)
                .accessibilityElement(children: .combine)
        }
    }

    /// 名字後面接小字；一行放不下時小字換到下一行
    private func line(_ name: String, _ note: String) -> some View {
        HStack(spacing: Tokens.Store.spiritGap) {
            StoreSpiritIcon(kind: spirit.kind, learned: spirit.learned)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: Tokens.Store.rowGap) {
                    words(name, note)
                }
                VStack(alignment: .leading, spacing: Tokens.Store.lineGap) {
                    words(name, note)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .multilineTextAlignment(.leading)
    }

    @ViewBuilder
    private func words(_ name: String, _ note: String) -> some View {
        Text(name)
            .font(Tokens.Store.titleFont)
            .foregroundStyle(Tokens.Pixel.ink)
        Text(note)
            .font(Tokens.Store.smallFont)
            .foregroundStyle(Tokens.Pixel.inkSub)
    }
}

/// 精怪的小圖：跟場景上走來走去的同一張；學會之後是念頭樹洞、守門人。純裝飾。
struct StoreSpiritIcon: View {
    var kind: TribeSpiritKind
    var learned: Bool
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let sprite = learned ? PixelArt.ritual(kind) : PixelArt.spirit(kind)
        let inks = PixelInks.scene(dark: colorScheme == .dark)
        let scale = displayScale
        Canvas { context, canvasSize in
            guard let sprite else { return }
            let spot = PixelIcon.spot(sprite, size: canvasSize, displayScale: scale)
            PixelPainter.draw(sprite, in: &context, at: spot, inks: inks, displayScale: scale)
        }
        .frame(width: Tokens.Store.spiritIcon, height: Tokens.Store.spiritIcon)
        .accessibilityHidden(true)
    }
}
