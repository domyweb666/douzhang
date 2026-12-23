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
            // 地圖的九種建築 12-24 起讀檔時就拆掉全退了，這裡只會有標籤線的房子與小東西
            case let .done(built): TribeDoneBody(built: built, plot: plot)
            // 還沒開的地不會開半頁（TribeDesk.tap 只出那句話）
            case .locked: EmptyView()
            }
        }
    }
}

/// 空地：現在蓋得起的每一樣一列，點了就在這塊地動工。蓋不起的不列，最下面一句講還有幾樣。
/// 下一棟還不會蓋的排在蓋得起的後面：寫要先學會蓋法與幾份，右邊「看樹」，點了開樹頁停在那一顆。
struct TribeMenu: View {
    var shot: TribeSnapshot
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(TribeDesk.self) private var desk

    var body: some View {
        let ready = shot.offers.filter(\.canStart)
        let gated = shot.offers.filter { $0.gate != nil }
        let waiting = shot.offers.count - ready.count - gated.count
        SheetCard(title: WordsTribeUI.menuTitle) {
            VStack(alignment: .leading, spacing: .zero) {
                if ready.isEmpty {
                    note(WordsTribeUI.menuShort)
                }
                ForEach(ready) { offer in
                    row(offer)
                }
                ForEach(gated) { offer in
                    if let node = offer.gate {
                        gateRow(offer, node: node)
                    }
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
        line(offer, note: WordsTribeUI.offerCost(offer), tail: WordsTribeUI.have(offer.balance)) {
            start(offer)
        }
        .accessibilityLabel(WordsTribeUI.offerSpoken(offer))
    }

    /// 還不會蓋的那一列：圖是還沒蓋的樣子，點了半頁先收、收好才開樹頁（TribeDesk.seeTree）。
    private func gateRow(_ offer: TribeOffer, node: TreeNode) -> some View {
        let learn = shot.tree.cell(node)?.cost ?? 0
        return line(
            offer,
            note: WordsTribeUI.gateCost(offer, learn: learn),
            tail: WordsTribeUI.seeTree,
            built: false
        ) {
            desk.seeTree(.node(node))
        }
        .accessibilityLabel(WordsTribeUI.gateSpoken(offer, learn: learn))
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
                PixelIcon(
                    god: offer.god,
                    tier: offer.tier,
                    color: offer.color,
                    built: built,
                    size: Tokens.TribePage.icon
                )
                VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                    Text(WordsTribeUI.offerName(offer))
                        .font(Tokens.Fonts.bodyStrong)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                    Text(note)
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                pill(tail)
            }
            .padding(.vertical, Tokens.Layout.item)
            .frame(minHeight: Tokens.Shape.row)
            .contentShape(Rectangle())
            .overlay(alignment: .top) {
                Tokens.Colors.separator.frame(height: Tokens.Shape.hairline)
            }
        }
        .buttonStyle(FadeStyle())
    }

    /// 右邊那顆小膠囊：「你有 120」「看樹」。
    private func pill(_ text: String) -> some View {
        Text(text)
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

/// 蓋好的：幾份什麼蓋的、哪位神管（小東西沒有神那一句），大房子多一行它在樹上開出什麼與「去樹上看」。
/// 下面文字鈕：大房子可以搬到別塊地（不花物資）；拆掉會全部退回、可以再蓋，所以不另外跳確認框。
/// 後面還有更高的一棟時，按拆只出一句話；開出的東西學過了就沒有拆的鈕，只寫那一句。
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
                opened
                TribePlotSources(plot: plot, tagName: built.tagName)
                actions
            }
        }
    }

    /// 它開出的那幾顆與「去樹上看」（停在那一排的技術）。小東西沒有。
    @ViewBuilder private var opened: some View {
        if let node = built.opens.first(where: { $0.branch == .tech }) ?? built.opens.first {
            Text(WordsTribeUI.opened(built))
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            BigButton(label: WordsTribeUI.toTree, second: true) {
                desk.seeTree(.node(node))
            }
        }
    }

    @ViewBuilder private var actions: some View {
        if built.tier >= 1 {
            TextButton(label: WordsTribeUI.moveHouse, tone: .secondary) {
                desk.beginMove(from: plot)
            }
            .frame(maxWidth: .infinity)
        }
        if built.isRooted {
            Text(WordsTribeUI.rooted)
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            TextButton(label: WordsTribeUI.tearDown(built), tone: .secondary) { clear() }
                .frame(maxWidth: .infinity)
        }
    }

    private func clear() {
        guard let book else { return }
        desk.clear(state: model.state, book: book, trips: trips, now: TimeText.nowMillis())
    }
}
