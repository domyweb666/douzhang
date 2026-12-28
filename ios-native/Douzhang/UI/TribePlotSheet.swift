import SwiftUI

/// 點一塊地開的半頁，三種內容照那塊地現在的樣子：空地是選單、工地是送物資、蓋好的是說明與拆掉。
/// 動工、送、拆成功後半頁就收（TribeDesk）；收起來滑下去的那一下內容不跟著換，
/// 所以先把開著時的那一份留著（held），不然拆掉的瞬間會閃成空地的選單。
struct TribePlotSheet: View {
    var plot: Int
    @Environment(TribeDesk.self) private var desk
    @State private var held: TribeSnapshot?

    private var shot: TribeSnapshot? {
        desk.picked == plot ? desk.snapshot : held ?? desk.snapshot
    }

    var body: some View {
        content
            .onChange(of: desk.snapshot, initial: true) { _, next in
                if desk.picked == plot {
                    held = next
                }
            }
    }

    @ViewBuilder private var content: some View {
        if let shot, shot.plots.indices.contains(plot) {
            switch shot.plots[plot] {
            case .empty: TribeMenu(shot: shot)
            case let .site(built): TribeSiteBody(built: built, plot: plot)
            case let .done(built): TribeDoneBody(built: built, plot: plot)
            // 還沒開的地不會開半頁（TribeDesk.tap 只出那句話）
            case .locked: EmptyView()
            }
        }
    }
}

/// 空地：蓋得起的房子在前，點了就在這塊地蓋好；再來是還不夠的「下一樣」（右邊「看樹」，開樹頁停在那一樣）；
/// 最後是蓋得起的小東西。其他的不列，最下面一顆「去科技樹看全部」。
/// 地上從來沒動過時只列第一樣，下面一行講之後要幾份；蓋過就是完整的選單。
struct TribeMenu: View {
    var shot: TribeSnapshot
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(TribeDesk.self) private var desk

    var body: some View {
        if case let .plant(offer)? = shot.step {
            first(offer)
        } else {
            menu
        }
    }

    private func first(_ offer: TribeOffer) -> some View {
        SheetCard(title: WordsTribeUI.menuTitle) {
            VStack(alignment: .leading, spacing: .zero) {
                row(offer)
                note(WordsTribeGuide.firstNote(offer, gain: shot.lastGain))
                    .padding(.top, Tokens.Layout.group)
            }
        }
    }

    private var menu: some View {
        let ready = shot.offers.filter(\.canStart)
        let next = shot.offers.first { $0.item == shot.grove.next.item && !$0.canStart }
        return SheetCard(title: WordsTribeUI.menuTitle) {
            VStack(alignment: .leading, spacing: .zero) {
                if ready.isEmpty {
                    note(WordsTribeUI.menuShort)
                }
                ForEach(ready.filter { $0.tier > 0 }) { offer in
                    row(offer)
                }
                if let next {
                    nextRow(next)
                }
                ForEach(ready.filter { $0.tier == 0 }) { offer in
                    row(offer)
                }
                TextButton(label: WordsTribeUI.menuAll, tone: .secondary) { desk.seeTree() }
                    .frame(maxWidth: .infinity)
                    .padding(.top, Tokens.Layout.group)
            }
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Fonts.sub)
            .foregroundStyle(Tokens.Pixel.inkSub)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// 蓋得起的那一列：右邊一顆「蓋」。手上有幾份看上面的物資條，讀屏照舊念進那一句。
    private func row(_ offer: TribeOffer) -> some View {
        line(offer, note: WordsTribeUI.offerCost(offer), tail: WordsPixelSheet.build) {
            start(offer)
        }
        .accessibilityLabel(WordsTribeUI.offerSpoken(offer))
    }

    /// 還不夠的下一樣：圖是還沒蓋的樣子，點了半頁先收、收好才開樹頁（TribeDesk.seeTree）。
    private func nextRow(_ offer: TribeOffer) -> some View {
        line(
            offer,
            note: WordsTribeUI.offerLack(offer),
            tail: WordsTribeUI.seeTree,
            built: false
        ) {
            desk.seeTree(offer.item)
        }
        .accessibilityLabel(WordsTribeUI.nextSpoken(offer))
    }

    private func line(
        _ offer: TribeOffer,
        note: String,
        tail: String,
        built: Bool = true,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: Tokens.Layout.group) {
                PixelSheetTile {
                    PixelIcon(
                        god: offer.god,
                        tier: offer.tier,
                        color: offer.color,
                        built: built,
                        size: Tokens.PixelSheet.tile
                    )
                }
                VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                    Text(WordsTribeUI.offerName(offer))
                        .font(Tokens.PixelSheet.rowFont)
                        .foregroundStyle(Tokens.Pixel.ink)
                    // 可能是兩種物資：不放色塊，名字寫在句子裡
                    Text(note)
                        .font(Tokens.PixelSheet.noteFont)
                        .foregroundStyle(Tokens.Pixel.inkSub)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                // 蓋得起的是主按鈕的樣子，還不夠的是紙鈕
                PixelSheetAct(text: tail, look: built ? .main : .paper)
            }
            .padding(.vertical, Tokens.Layout.tight)
            .frame(minHeight: Tokens.PixelSheet.rowTall)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) { PixelDivider() }
        }
        .buttonStyle(PixelSheetRowStyle())
    }

    private func start(_ offer: TribeOffer) {
        guard let book else { return }
        let now = TimeText.nowMillis()
        desk.start(offer, state: model.state, book: book, trips: trips, now: now)
    }
}

/// 工地：蓋到幾成、一顆大鈕把手上的物資送過去（送到滿或送光），下面一顆文字鈕不蓋了。
/// 不蓋了會全部退回、可以再蓋，所以不另外跳確認框。
/// 介面改版 DD3 照稿子排：最上面一塊是大圖框與份數（PixelSheetSiteHead），「這幾趟蓋的」在最下面。
struct TribeSiteBody: View {
    var built: TribeBuilt
    var plot: Int
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(TribeDesk.self) private var desk

    var body: some View {
        let canGive = built.canGive >= 1
        SheetCard(title: WordsTribeUI.thingTitle(built)) {
            VStack(alignment: .leading, spacing: Tokens.Layout.group) {
                PixelSheetSiteHead(built: built)
                BigButton(
                    label: canGive ? WordsTribeUI.give(built) : WordsTribeUI.giveNone(built),
                    disabled: !canGive
                ) {
                    give()
                }
                TextButton(label: WordsTribeUI.drop(built), tone: .secondary) { clear() }
                    .frame(maxWidth: .infinity)
                TribePlotSources(plot: plot, tagName: built.tagName)
            }
        }
    }

    private func give() {
        guard let book else { return }
        desk.give(state: model.state, book: book, trips: trips, now: TimeText.nowMillis())
    }

    private func clear() {
        guard let book else { return }
        desk.clear(state: model.state, book: book, trips: trips, now: TimeText.nowMillis())
    }
}

/// 蓋好的：幾份什麼蓋的、哪位神管（小東西沒有神那一句），大房子多一行它在樹上開出什麼與「去樹上看」。
/// 下面兩顆紙鈕並排：大房子可以搬到別塊地（不花物資）；拆掉會全部退回、可以再蓋，所以不另外跳確認框。
/// 後面還有更高的一棟時，按拆只出一句話；開出的東西學過了就沒有拆的鈕，只寫那一句。
/// 介面改版 DD3 照稿子排：「去樹上看」是主按鈕，「這幾趟蓋的」在最下面。
struct TribeDoneBody: View {
    var built: TribeBuilt
    var plot: Int
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(TribeDesk.self) private var desk

    var body: some View {
        SheetCard(title: WordsTribeUI.thingTitle(built)) {
            VStack(alignment: .leading, spacing: Tokens.Layout.group) {
                PixelSheetDoneHead(built: built)
                opened
                actions
                TribePlotSources(plot: plot, tagName: built.tagName)
            }
        }
    }

    /// 它開出的那幾顆與「去樹上看」（停在那一排的技術）。小東西沒有。
    @ViewBuilder private var opened: some View {
        if let node = built.opens.first(where: { $0.branch == .tech }) ?? built.opens.first {
            Text(WordsTribeUI.opened(built))
                .font(Tokens.Pixel.fontMid)
                .foregroundStyle(Tokens.Pixel.ink)
                .fixedSize(horizontal: false, vertical: true)
            BigButton(label: WordsTribeUI.toTree) {
                desk.seeTree(GroveItem(god: built.god, tier: node.row + 1))
            }
        }
    }

    /// 搬與拆兩顆紙鈕並排；只有一顆（小東西只能拆、學過的只能搬）就佔滿整排。
    @ViewBuilder private var actions: some View {
        let canMove = built.tier >= 1
        if canMove || !built.isRooted {
            PixelSheetPair {
                if canMove {
                    PixelSheetPaper(label: WordsTribeUI.moveHouse) {
                        desk.beginMove(from: plot)
                    }
                }
                if !built.isRooted {
                    PixelSheetPaper(label: WordsTribeUI.tearDown(built)) { clear() }
                }
            }
        }
        if built.isRooted {
            Text(WordsTribeUI.rooted)
                .font(Tokens.PixelSheet.noteFont)
                .foregroundStyle(Tokens.Pixel.inkSub)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func clear() {
        guard let book else { return }
        desk.clear(state: model.state, book: book, trips: trips, now: TimeText.nowMillis())
    }
}
