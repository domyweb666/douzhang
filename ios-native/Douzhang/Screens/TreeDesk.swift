import Foundation
import Observation

/// 樹頁共用的那一份：開著沒、看哪一頁、選著哪顆，還有從樹回部落選地的兩種模式。
/// 掛在 TribeDesk 底下（TribeDesk.tree，TripDesk 的做法）；TribeDesk.refresh 算完把樹那一份交過來。
/// 首頁與整頁部落各掛一個樹頁，開關只有這一份，才不會兩邊各開各的。
@MainActor
@Observable
final class TreeDesk {
    private(set) var shot: TreeShot?
    var isOpen = false
    /// 看哪一頁：標籤編號；nil＝「合」
    var page: String?
    var picked: TreeKey?
    /// 選地模式：要蓋哪一棟、要搬哪一塊地上的
    var planting: TreeNode?
    var moving: Int?
    /// 點亮幾顆了：數字變了輕震一下
    private(set) var lights = 0
    /// 選過頁了沒：page 是 nil 也可能是選了「合」
    @ObservationIgnored private var hasPage = false

    func refresh(_ next: TreeShot?) {
        if next != shot {
            shot = next
        }
    }

    /// 開樹頁。帶著某一顆就停在它那一頁、選著它；沒帶就停在上次看的那一頁。選地模式先收掉。
    func open(at key: TreeKey?) {
        planting = nil
        moving = nil
        if let key {
            show(key)
        }
        isOpen = true
    }

    /// 跳到那一顆在的那一頁、選著它。
    func show(_ key: TreeKey) {
        switch key {
        case let .node(node): page = node.typeId
        case .join: page = nil
        }
        picked = key
        hasPage = true
    }

    /// 點了分頁：換頁，選著的那顆放掉。
    func turn(to next: String?) {
        hasPage = true
        guard next != page else { return }
        page = next
        picked = nil
    }

    /// 樹頁出現時叫：第一次開停在現在選著的標籤；上次那一頁的標籤被刪了就回第一頁。
    func settle(first typeId: String) {
        guard let shot else { return }
        let ids = shot.lines.map(\.stock.id)
        if !hasPage {
            hasPage = true
            page = ids.contains(typeId) ? typeId : ids.first
        } else if let now = page, !ids.contains(now) {
            page = ids.first
            picked = nil
        }
    }

    /// 說明卡按了「去部落選一塊地蓋」：樹頁收掉，進選地模式。
    func plant(_ node: TreeNode) {
        planting = node
        isOpen = false
    }

    /// 開始計時、響了、部落關掉：樹頁與選地模式都收。上次看的那一頁留著。
    func closeAll() {
        if isOpen {
            isOpen = false
        }
        if picked != nil {
            picked = nil
        }
        if planting != nil {
            planting = nil
        }
        if moving != nil {
            moving = nil
        }
    }

    // MARK: 會花物資的兩個動作（成功失敗都整份重算一次：失敗多半是畫面拿著舊的）

    /// 點亮一顆。成功就記一次，樹頁看到數字變了輕震。
    func light(_ key: TreeKey, at bench: TreeBench, now: Millis) -> Result<TreeDone, TribeFail> {
        let result = bench.book.light(key, state: bench.state, now: now)
        bench.refresh(now: now)
        if case .success = result {
            lights += 1
        }
        return result
    }

    /// 換物資：拿 swapLot 份。
    func swap(
        from: String,
        to target: String,
        at bench: TreeBench,
        now: Millis
    ) -> Result<TreeDone, TribeFail> {
        let got = TreeFind.swapLot
        let state = bench.state
        let result = bench.book.swap(from: from, to: target, got: got, state: state, now: now)
        bench.refresh(now: now)
        return result
    }
}

/// 樹上的動作要用到的那幾樣，包成一份傳（畫面從環境值拿齊了才給）。
@MainActor
struct TreeBench {
    var desk: TribeDesk
    var state: AppState
    var book: TribeBook
    var trips: TripBook?

    /// 整份重算。出門紀錄要帶：以前地圖搬回來的物資算在餘額裡。
    func refresh(now: Millis) {
        desk.refresh(state, book: book, trips: trips, now: now)
    }
}

/// 在樹那一份裡找東西。
enum TreeFind {
    /// 換物資一次拿幾份（規格 1.7）
    static let swapLot = 10

    static func line(_ shot: TreeShot, _ typeId: String?) -> TreeLine? {
        guard let typeId else { return nil }
        return shot.lines.first { $0.stock.id == typeId }
    }

    static func cell(_ shot: TreeShot, _ node: TreeNode) -> TreeCell? {
        guard let line = line(shot, node.typeId) else { return nil }
        return column(line, node.branch).first { $0.node.row == node.row }
    }

    static func join(_ shot: TreeShot, _ kind: TreeJoinKind) -> TreeJoinCell? {
        shot.joins.first { $0.kind == kind }
    }

    static func column(_ line: TreeLine, _ branch: TreeBranch) -> [TreeCell] {
        switch branch {
        case .learn: line.trunk
        case .tech: line.tech
        case .rite: line.rite
        }
    }

    /// 「合」要付的那幾個標籤，照分頁的順序；不在分頁上的（還沒有自訂標籤）排最後。
    static func payers(_ shot: TreeShot, _ join: TreeJoinCell) -> [String] {
        let order = shot.lines.map(\.stock.id)
        let known = order.filter { join.parts[$0] != nil }
        return known + join.parts.keys.filter { !order.contains($0) }.sorted()
    }

    /// 「合」這一顆現在付得起：開了，而且每一種都不差。
    static func canPay(_ join: TreeJoinCell) -> Bool {
        join.state == .open && join.need.values.allSatisfy { $0 <= 0 }
    }
}

/// 說明卡那顆鈕現在是哪一種。前四種按得下去，後面的是灰的。
enum TreeAsk: Equatable {
    /// 學會蓋法、學會技術或祭典或「合」：要幾份
    case learn(Int), light(Int)
    /// 去部落選一塊地蓋、回部落送物資
    case plant, send
    /// 還差幾份
    case short(Int)
    /// 要先蓋好哪幾棟
    case wait([TreeNode])
    /// 這條線還有工地沒蓋完
    case busy
    case built, learned

    var isActive: Bool {
        switch self {
        case .learn, .light, .plant, .send: true
        default: false
        }
    }

    static func make(_ cell: TreeCell, in line: TreeLine) -> TreeAsk {
        switch state(cell) {
        case .locked: .wait([before(cell.node)])
        case .open: open(cell)
        case .learned: line.trunk.contains { $0.state == .site } ? .busy : .plant
        case .site: .send
        case .built: .built
        case .done: .learned
        }
    }

    static func make(_ join: TreeJoinCell) -> TreeAsk {
        switch join.state {
        case .open:
            let need = join.need.values.reduce(0) { $0 + max(0, $1) }
            return need >= 1 ? .short(need) : .light(join.parts.values.reduce(0, +))
        case .locked:
            return .wait(join.waits)
        default:
            return .learned
        }
    }

    /// 第一棟開局就會蓋：萬一規則那邊給的是「可以學、0 份」，畫面一樣當成會蓋了。
    static func state(_ cell: TreeCell) -> TreeState {
        let free = cell.node.branch == .learn && cell.state == .open && cell.cost <= 0
        return free ? .learned : cell.state
    }

    /// 可以點的那一格：物資不夠寫還差幾份，夠了才是學或點亮。
    private static func open(_ cell: TreeCell) -> TreeAsk {
        if cell.need >= 1 {
            return .short(cell.need)
        }
        return pay(cell)
    }

    private static func pay(_ cell: TreeCell) -> TreeAsk {
        cell.node.branch == .learn ? .learn(cell.cost) : .light(cell.cost)
    }

    /// 要先蓋好哪一棟：房子看上一棟，技術與祭典看同一排的房子。
    private static func before(_ node: TreeNode) -> TreeNode {
        let row = node.branch == .learn ? max(0, node.row - 1) : node.row
        return TreeNode(typeId: node.typeId, branch: .learn, row: row)
    }
}
