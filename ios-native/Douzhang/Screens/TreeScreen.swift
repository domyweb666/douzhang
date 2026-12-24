import SwiftUI

/// 科技樹：整頁（fullScreenCover）。首頁與整頁部落各掛一個，開關是同一份（TribeDesk.tree.isOpen）。
/// 最上面是回部落、標題、這條線的餘額；再來分頁、一行小字、格子，最下面是說明卡。
/// 學了才能在地上蓋：說明卡的鈕點亮選著的那一顆，或是收掉這一頁回部落選地。
/// 物資不夠時鈕是灰的、寫還差幾份；沒有紅字、不催。計時中進不來（入口不出現，開著的由 closeAll 收）。
/// 格子、分頁、最上面那排的字最多放大到 accessibility1；說明卡不設上限，自己長高。
/// 12-24 介面改版（DD5）：整頁是中階羊皮紙，節點、分頁、餘額、說明卡都是像素框；流程沒動。
struct TreeScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?

    var body: some View {
        ZStack(alignment: .top) {
            Tokens.Pixel.parch.ignoresSafeArea()
            if let desk, let shot = desk.tree.shot {
                GeometryReader { proxy in
                    page(shot, desk: desk, most: proxy.size.height * Tokens.TreePage.cardShare)
                }
            }
        }
        // 點亮之後那句話：這一頁蓋住了首頁與整頁部落的那一條，自己疊一條
        .overlay(alignment: .top) {
            TribeToastLine(toast: desk?.toast)
                .padding(.horizontal, Tokens.Layout.screenMargin)
        }
        .haptic(.impact(weight: .light), trigger: desk?.tree.lights ?? 0)
        .onAppear { desk?.tree.settle(first: model.state.settings.typeId) }
    }

    private func page(_ shot: TreeShot, desk: TribeDesk, most: CGFloat) -> some View {
        let tree = desk.tree
        let line = TreeFind.line(shot, tree.page)
        return VStack(spacing: .zero) {
            Group {
                header(line, tree: tree)
                TreeTabs(shot: shot, page: tree.page) { tree.turn(to: $0) }
                note(line)
                grid(shot, line: line, tree: tree)
                    .frame(maxHeight: .infinity)
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            TreeCard(text: TreeCardText.make(shot, picked: tree.picked), most: most) { ask in
                act(ask, desk: desk)
            }
        }
    }

    @ViewBuilder
    private func grid(_ shot: TreeShot, line: TreeLine?, tree: TreeDesk) -> some View {
        if let line {
            TreeGrid(line: line, picked: tree.picked) { tree.picked = $0 }
        } else {
            TreeJoinGrid(shot: shot, picked: tree.picked) { tree.picked = $0 }
        }
    }

    // MARK: 最上面那排與分頁下面那一行

    private func header(_ line: TreeLine?, tree: TreeDesk) -> some View {
        HStack(spacing: Tokens.Layout.item) {
            back(tree)
            Spacer(minLength: .zero)
            purse(line)
        }
        .frame(maxWidth: .infinity)
        .overlay {
            Text(WordsTree.title)
                .font(Tokens.Pixel.fontBig)
                .foregroundStyle(Tokens.Pixel.ink)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.horizontal, Tokens.Layout.item)
        .padding(.top, Tokens.Layout.item)
    }

    /// 回部落：像素箭頭加兩個字，按下變淡。
    private func back(_ tree: TreeDesk) -> some View {
        Button {
            tree.isOpen = false
        } label: {
            HStack(spacing: Tokens.Pixel.unitSmall) {
                PixelTreeMark(kind: .back)
                    .frame(width: Tokens.PixelTree.backGlyph, height: Tokens.PixelTree.backGlyph)
                    .accessibilityHidden(true)
                Text(WordsPixelTree.back)
            }
            .font(Tokens.Pixel.fontMid)
            .foregroundStyle(Tokens.Pixel.ink)
            .lineLimit(1)
            .frame(minHeight: Tokens.Shape.tapMin)
            .padding(.horizontal, Tokens.Layout.item)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(WordsTree.backSpoken)
    }

    /// 這條線的餘額（色塊、物資名、點陣數字）；「合」那一頁寫兩種各付一半。
    private func purse(_ line: TreeLine?) -> some View {
        HStack(spacing: Tokens.Layout.tight) {
            if let line {
                PixelSwatch(
                    color: Tokens.Tomato.fill(line.stock.color),
                    size: Tokens.PixelTree.purseSwatch
                )
                Text(WordsTribe.goodsName(line.stock.goods))
                PixelDigits(text: String(line.stock.balance))
            } else {
                Text(WordsTree.joinPurse)
            }
        }
        .font(Tokens.PixelTree.nameFont)
        .foregroundStyle(Tokens.Pixel.ink)
        .lineLimit(1)
        .padding(.horizontal, Tokens.PixelTree.pursePad)
        .frame(minHeight: Tokens.PixelTree.purseTall)
        .pixelFrame(fill: Tokens.Pixel.parchHi, unit: Tokens.Pixel.unitSmall)
        .padding(.trailing, Tokens.Layout.item)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            line.map { WordsTribeUI.stockSpoken($0.stock) } ?? WordsTree.joinPurse
        )
    }

    /// 分頁下面那一行：怎麼換到這種物資、是哪位神的，中間一條直線隔開；放在正中間。
    private func note(_ line: TreeLine?) -> some View {
        HStack(spacing: Tokens.Layout.item) {
            Text(line.map { WordsTree.source($0.stock) } ?? WordsTree.joinNote)
            if let line {
                Tokens.Pixel.inkSub
                    .frame(width: Tokens.Pixel.unitSmall, height: Tokens.PixelTree.noteBar)
                    .accessibilityHidden(true)
                Text(WordsTribe.godName(line.stock.god))
            }
        }
        .font(Tokens.Fonts.tab)
        .foregroundStyle(Tokens.Pixel.inkSub)
        .lineLimit(1)
        .minimumScaleFactor(Tokens.TreePage.nameShrink)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Tokens.Layout.cardPad)
        .padding(.vertical, Tokens.Layout.tight)
    }

    // MARK: 說明卡那顆鈕

    private func act(_ ask: TreeAsk, desk: TribeDesk) {
        let tree = desk.tree
        switch ask {
        case .learn, .light:
            if let key = tree.picked {
                light(key, desk: desk)
            }
        case .plant:
            if case let .node(node)? = tree.picked {
                tree.plant(node)
            }
        case .send:
            tree.isOpen = false
        default:
            break
        }
    }

    /// 點亮：扣物資、整份重算、輕震一次（TreeDesk.lights）、最上面講一句（讀屏也念）。
    /// 失敗多半是畫面拿著舊的，重算完鈕自己會變灰，不另外出字。
    private func light(_ key: TreeKey, desk: TribeDesk) {
        guard let book else { return }
        let bench = TreeBench(desk: desk, state: model.state, book: book, trips: trips)
        let result = desk.tree.light(key, at: bench, now: TimeText.nowMillis())
        guard case .success = result, let shot = desk.tree.shot else { return }
        // 樹頁收起來就看得到村民還在拜；「合」是整個部落的事，全部的人拜。震動 TreeDesk 已經給過
        desk.bow(at: nil, full: isJoin(key), shakes: false)
        desk.say(TreeCardText.litLine(shot, key: key), seconds: Tokens.TribePage.toastLong)
    }

    private func isJoin(_ key: TreeKey) -> Bool {
        if case .join = key {
            return true
        }
        return false
    }
}
