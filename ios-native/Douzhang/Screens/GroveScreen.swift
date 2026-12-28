import SwiftUI

/// 科技樹：整頁（fullScreenCover）。首頁與整頁部落各掛一個，開關是同一份（TribeDesk.tree.isOpen），
/// 選著哪一樣是 TribeDesk.treeItem。
/// 由上到下：回部落與標題、「下一樣」、五排六格；點了一格，下面才出現說明卡。
/// 說明卡跟捲動區上下排，不是疊著：點到的那一格不會被蓋住，被切到就捲到看得見。
/// 計時中進不來（入口不出現，開著的由 closeAll 收）。整頁的字最多放大到 accessibility1。
struct GroveScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?

    var body: some View {
        ZStack(alignment: .top) {
            Tokens.Pixel.parch.ignoresSafeArea()
            if let desk, let shot = desk.snapshot {
                GeometryReader { proxy in
                    page(shot, desk: desk, most: proxy.size.height * Tokens.GrovePage.cardShare)
                }
            }
        }
        // 釘住、送完那句話：這一頁蓋住了首頁與整頁部落的那一條，自己疊一條
        .overlay(alignment: .top) {
            TribeToastLine(toast: desk?.toast)
                .padding(.horizontal, Tokens.Layout.screenMargin)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private func page(_ shot: TribeSnapshot, desk: TribeDesk, most: CGFloat) -> some View {
        VStack(spacing: .zero) {
            GroveHeader { desk.tree.isOpen = false }
            GroveScroll(picked: desk.treeItem) {
                GroveNextCard(look: GroveNextLook.make(shot, tag: tag(in: shot))) { pin($0) }
                GroveGrid(rows: GroveLook.rows(shot, picked: desk.treeItem)) { desk.treeItem = $0 }
            }
            if let item = desk.treeItem, let cell = shot.grove.cell(item) {
                GroveCardFit(most: most) {
                    GroveCard(
                        look: GroveCardLook.make(cell, in: shot),
                        onClose: { desk.treeItem = nil },
                        onAsk: { act($0, item: item) }
                    )
                }
                .background(GroveCardFloor())
                .accessibilityAction(.escape) { desk.treeItem = nil }
            }
        }
    }

    /// 不釘的時候寫「工作帶石頭」：現在選著的那個標籤
    private func tag(in shot: TribeSnapshot) -> GroveTag {
        let type = Machine.typeOf(model.state, model.state.settings.typeId)
        return GroveTag(name: type.name, goods: Grove.goods(typeId: type.id))
    }

    // MARK: 動作

    private var bench: TreeBench? {
        guard let desk, let book else { return nil }
        return TreeBench(desk: desk, state: model.state, book: book, trips: trips)
    }

    private func act(_ ask: GroveAsk, item: GroveItem) {
        switch ask {
        case .plant: desk?.pick(item)
        case .pin: pin(item.text)
        case .send: send(item)
        case .pinned, .shut: break
        }
    }

    private func pin(_ text: String) {
        bench?.pin(text, now: TimeText.nowMillis())
    }

    private func send(_ item: GroveItem) {
        bench?.send(to: item, now: TimeText.nowMillis())
    }
}

/// 樹頁上的兩個動作。做完都整份重算：首頁、下一樣、三十格是同一份。
extension TreeBench {
    /// 釘這一樣、不釘（空字串）、讓村民挑（GrovePin.auto）。釘住了才講一句，讀屏也念。
    func pin(_ text: String, now: Millis) {
        let isDone = book.pin(text, now: now)
        refresh(now: now)
        if isDone, let item = GroveItem(text) {
            let name = WordsTribe.thingName(item.god, tier: item.tier)
            desk.say(WordsGrove.pinned(name))
        }
    }

    /// 送物資到以前的工地。別台可能剛改過地塊：先算最新的，再找它在哪一塊。
    func send(to item: GroveItem, now: Millis) {
        desk.catchUp(state, book: book, trips: trips, now: now)
        guard let shot = desk.snapshot, let site = GroveLook.site(item, in: shot) else { return }
        let result = book.give(at: site.plot, state: state, now: now)
        desk.settle(result, state: state, book: book, trips: trips, now: now)
    }
}

/// 最上面那排：回部落、標題。
private struct GroveHeader: View {
    var onBack: () -> Void

    var body: some View {
        HStack(spacing: .zero) {
            Button(action: onBack) {
                HStack(spacing: Tokens.Pixel.unitSmall) {
                    PixelTreeMark()
                        .frame(
                            width: Tokens.GrovePage.backGlyph,
                            height: Tokens.GrovePage.backGlyph
                        )
                    Text(WordsGrove.back)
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
            Spacer(minLength: .zero)
        }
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
}

/// 捲動區：下一樣與五排。三十格不多，用平常的 VStack 一次排好，捲的時候不用再排（也不會碰到
/// LazyVStack 改捲動位置卡住的那個毛病）。選著的那一格被說明卡擠出去，就捲到剛好看得見。
private struct GroveScroll<Content: View>: View {
    var picked: GroveItem?
    @ViewBuilder var content: Content

    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(spacing: Tokens.GrovePage.rowGap) { content }
                    .padding(.horizontal, Tokens.GrovePage.side)
                    // 手指一碰就到格子，不先等 0.15 秒看是不是要捲；一捲起來系統照樣取消
                    .background(PromptTouches())
            }
            // 上下的留白給捲動區：捲到選著的那一格時，外面那一圈才不會被說明卡切掉
            .contentMargins(.vertical, Tokens.Layout.item, for: .scrollContent)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.height
            } action: { _ in
                show(picked, reader: reader)
            }
            .onChange(of: picked) { _, next in
                show(next, reader: reader)
            }
        }
    }

    private func show(_ item: GroveItem?, reader: ScrollViewProxy) {
        guard let item else { return }
        Feel.change { reader.scrollTo(item) }
    }
}
