import Foundation

/// 半頁收好之後要開的樹頁：停在哪一樣，nil 是不選。
struct TreeStop: Equatable {
    var item: GroveItem?
}

/// 科技樹接上部落的那幾件事：從地塊的半頁去樹上看、從樹回來選一塊地蓋、把蓋好的房子搬到別塊地。
extension TribeDesk {
    /// 去選一塊地蓋這一樣：樹頁與半頁收掉，進選地模式，點了空地就蓋（place）。
    /// 地滿了只講一句。休息時選地在整頁部落：從樹頁來的由 HomeTribe 接著開，從首頁來的自己開。
    func pick(_ item: GroveItem) {
        stopPlacing()
        picked = nil
        tree.isOpen = false
        let hasRoom = snapshot?.plots.contains { state in
            if case .empty = state {
                return true
            }
            return false
        }
        guard hasRoom == true else {
            say(WordsTribeUI.landFull)
            return
        }
        planting = item
    }

    /// 點了首頁「下一樣」那一顆：蓋得起的去選地，其他的開樹頁停在那一樣。
    /// 以前的工地已經有地了，也是去樹頁。真的要接著去部落選地（或地滿了要去拆）回 true。
    func follow(_ goal: GroveGoal) -> Bool {
        guard case let .ready(item) = goal, snapshot?.grove.cell(item)?.state == .ready else {
            openTree(at: goal.item)
            return false
        }
        pick(item)
        return true
    }

    /// 開樹頁並選到那一樣（treeItem）；沒給就只是打開。選地模式先收掉。
    func openTree(at item: GroveItem? = nil) {
        stopPlacing()
        treeItem = item
        // 舊的樹頁還看標籤那條線：停在同一棟
        let old = item.flatMap { item in
            TreeTable.presetId(item.god).map { id in
                TreeKey.node(TreeNode(typeId: id, branch: .learn, row: max(0, item.tier - 1)))
            }
        }
        tree.open(at: old)
    }

    /// 選地模式開著：要蓋樹上的一樣，或要搬一棟蓋好的。
    var placing: Bool {
        plantingItem != nil || tree.moving != nil
    }

    /// 選地模式要蓋的。舊的樹頁給的是節點（TreeDesk.plant），那一頁拿掉之後只剩 planting
    private var plantingItem: GroveItem? {
        planting ?? tree.planting.map { node in
            GroveItem(god: TribeRule.god(node.typeId), tier: node.row + 1)
        }
    }

    /// 選地模式最上面那一條字；沒在選是 nil。
    var placingLine: String? {
        if let from = tree.moving {
            guard let plots = snapshot?.plots, plots.indices.contains(from),
                  case let .done(built) = plots[from] else { return nil }
            return WordsTribeUI.moveBar(WordsTribe.thingName(built.god, tier: built.tier))
        }
        guard let item = plantingItem else { return nil }
        return WordsTribeUI.plantBar(WordsTribe.thingName(item.god, tier: item.tier))
    }

    /// 按了「取消」。
    func stopPlacing() {
        planting = nil
        tree.planting = nil
        tree.moving = nil
    }

    /// 蓋好的房子半頁按了「搬到別塊地」：半頁收掉，進選地模式。
    func beginMove(from plot: Int) {
        stopPlacing()
        tree.moving = plot
        picked = nil
    }

    /// 選地模式點了一塊地：空地才算，在那裡動工或把房子搬過去；有東西的、還沒開的地不做事。
    /// 那一棟現在蓋不了（別台剛動工了同一條線、標籤刪了）就只離開選地模式。
    func place(at plot: Int, state: AppState, book: TribeBook, trips: TripBook?, now: Millis) {
        guard let snapshot, snapshot.plots.indices.contains(plot),
              case .empty = snapshot.plots[plot] else { return }
        if let from = tree.moving {
            tree.moving = nil
            catchUp(state, book: book, trips: trips, now: now)
            let result = book.move(from: from, to: plot, state: state, now: now)
            settle(result, state: state, book: book, trips: trips, now: now)
            return
        }
        guard let item = plantingItem else { return }
        stopPlacing()
        guard let offer = snapshot.offers.first(where: { $0.item == item }) else { return }
        guard offer.canStart else {
            say(WordsTribeUI.plantShort(offer))
            return
        }
        let bench = TreeBench(desk: self, state: state, book: book, trips: trips)
        start(offer, at: plot, bench: bench, now: now)
    }

    /// 從地塊的半頁去樹上看：半頁先收，收好了才開樹頁。
    /// 一個還沒收就開下一個，系統會丟掉後面那個。
    func seeTree(_ item: GroveItem? = nil) {
        treeNext = TreeStop(item: item)
        picked = nil
    }

    /// 地塊的半頁收好了（TribeYard 的 onDismiss）：有排著要看的那一顆就開樹頁。
    func sheetClosed() {
        guard let stop = treeNext else { return }
        treeNext = nil
        openTree(at: stop.item)
    }
}
