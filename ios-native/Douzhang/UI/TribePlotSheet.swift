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
            case let .done(built):
                if let craft = built.craft {
                    TribeCraftBody(kind: craft, built: built)
                } else {
                    TribeDoneBody(built: built, plot: plot)
                }
            // 還沒開的地不會開半頁（TribeDesk.tap 只出那句話）
            case .locked: EmptyView()
            }
        }
    }
}

/// 空地：現在蓋得起的每一樣一列，點了就在這塊地動工。蓋不起的不列，最下面一句講還有幾樣。
/// 最上面是倉庫裡的物資：首頁的物資列 12-23 起換成出門膠囊，要看多少在這裡看。
/// 再來是村民湊出東西才想到的（TribeCraftMenu），蓋不起也列，寫還差幾份。
struct TribeMenu: View {
    var shot: TribeSnapshot
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(TribeDesk.self) private var desk

    var body: some View {
        let ready = shot.offers.filter(\.canStart)
        let waiting = shot.offers.count - ready.count
        SheetCard(title: WordsTribeUI.menuTitle) {
            VStack(alignment: .leading, spacing: .zero) {
                TribeStockRow(stocks: shot.stocks)
                    .padding(.bottom, Tokens.Layout.group)
                TribeCraftMenu(offers: shot.craftOffers)
                if ready.isEmpty {
                    note(WordsTribeUI.menuShort)
                }
                ForEach(ready) { offer in
                    row(offer)
                }
                if waiting >= 1 {
                    note(WordsTribeUI.menuWait(waiting))
                        .padding(.top, Tokens.Layout.group)
                }
            }
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Fonts.sub)
            .foregroundStyle(Tokens.Colors.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func row(_ offer: TribeOffer) -> some View {
        Button {
            start(offer)
        } label: {
            HStack(spacing: Tokens.Layout.group) {
                PixelIcon(
                    god: offer.god,
                    tier: offer.tier,
                    color: offer.color,
                    built: true,
                    size: Tokens.TribePage.icon
                )
                VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                    Text(WordsTribeUI.offerName(offer))
                        .font(Tokens.Fonts.bodyStrong)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                    Text(WordsTribeUI.offerCost(offer))
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                have(offer.balance)
            }
            .padding(.vertical, Tokens.Layout.item)
            .frame(minHeight: Tokens.Shape.row)
            .contentShape(Rectangle())
            .overlay(alignment: .top) {
                Tokens.Colors.separator.frame(height: Tokens.Shape.hairline)
            }
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(WordsTribeUI.offerSpoken(offer))
    }

    /// 右邊那顆小膠囊：「你有 120」。
    private func have(_ balance: Int) -> some View {
        Text(WordsTribeUI.have(balance))
            .font(Tokens.Fonts.chipSmall)
            .monospacedDigit()
            .foregroundStyle(Tokens.Colors.accentText)
            .lineLimit(1)
            .padding(.horizontal, Tokens.Layout.item)
            .padding(.vertical, Tokens.Layout.tight)
            .background(Tokens.Colors.soft, in: Capsule())
    }

    private func start(_ offer: TribeOffer) {
        guard let book else { return }
        let now = TimeText.nowMillis()
        desk.start(offer, state: model.state, book: book, trips: trips, now: now)
    }
}

/// 工地：蓋到幾成、一顆大鈕把手上的物資送過去（送到滿或送光），下面一顆文字鈕不蓋了。
/// 不蓋了會全部退回、可以再蓋，所以不另外跳確認框。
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
                Text(WordsTribeUI.halfway)
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                PixelRise(
                    god: built.god,
                    tier: built.tier,
                    color: built.color,
                    share: built.share,
                    size: Tokens.TribePage.iconLarge
                )
                .frame(maxWidth: .infinity)
                TribeBar(share: built.share, color: built.color)
                Text(WordsTribeUI.amount(built))
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                BigButton(
                    label: canGive ? WordsTribeUI.give(built) : WordsTribeUI.giveNone(built),
                    disabled: !canGive
                ) {
                    give()
                }
                TribePlotSources(plot: plot, tagName: built.tagName)
                TextButton(label: WordsTribeUI.drop(built), tone: .secondary) { clear() }
                    .frame(maxWidth: .infinity)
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

/// 「這幾顆番茄蓋的」那一區（TribeSourceList）要的資料：半頁打開時算一次留著。
/// 動工、送、拆成功後半頁滑下去的那一下不重算，才不會先閃掉（跟 TribePlotSheet.held 同一個理由）。
struct TribePlotSources: View {
    var plot: Int
    var tagName: String
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk
    @State private var held: [TribeSource]?

    var body: some View {
        TribeSourceList(sources: held ?? found, tagName: tagName)
            .onAppear { held = found }
    }

    private var found: [TribeSource] {
        guard let book else { return [] }
        return desk.sources(at: plot, state: model.state, book: book)
    }
}

/// 蓋好的：是用什麼換來的、哪位神管（小東西沒有神那一句），下面一顆文字鈕拆掉。
/// 拆掉會全部退回、可以再蓋，所以不另外跳確認框。後面還有更高的一棟時，按了只出一句話。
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
                PixelIcon(
                    god: built.god,
                    tier: built.tier,
                    color: built.color,
                    built: true,
                    size: Tokens.TribePage.iconLarge
                )
                .frame(maxWidth: .infinity)
                Text(WordsTribeUI.madeOf(built))
                    .font(Tokens.Fonts.body)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                if built.tier >= 1 {
                    Text(WordsTribeUI.godLine(built.god))
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                TribePlotSources(plot: plot, tagName: built.tagName)
                TextButton(label: WordsTribeUI.tearDown(built), tone: .secondary) { clear() }
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func clear() {
        guard let book else { return }
        desk.clear(state: model.state, book: book, trips: trips, now: TimeText.nowMillis())
    }
}
