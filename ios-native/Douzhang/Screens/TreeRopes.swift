import SwiftUI

/// 一條連線畫成哪一種：點亮了（實線、線色）、那一排的房子蓋好了還沒點（金色虛線）、
/// 還沒輪到（灰色虛線）。形狀（實線、虛線）與顏色都分。
enum TreeRopeLook: Equatable {
    case lit, near, far
}

/// 連線的規則與切法，都是純函式。12-24 介面改版（DD5）起連線不再自己算位置：
/// 每一段是排在方塊與方塊中間的一個 TreeRopeLine，位置跟著排版走，才會剛好接在像素框上。
enum TreeRopes {
    /// 房子往左（技術）、往右（祭典）那一條。那一欄沒有這一排就沒有線。
    static func side(_ cells: [TreeCell], row: Int, in line: TreeLine) -> TreeRopeLook? {
        guard cells.indices.contains(row), line.trunk.indices.contains(row) else { return nil }
        return look(isOn: cells[row].state == .done, isNear: line.trunk[row].state == .built)
    }

    /// 房子往下一棟那一條；最後一棟沒有。下一棟會蓋了就是實線。
    static func down(_ line: TreeLine, row: Int) -> TreeRopeLook? {
        guard line.trunk.indices.contains(row), line.trunk.indices.contains(row + 1) else {
            return nil
        }
        let isBuilt = line.trunk[row].state == .built
        return look(isOn: canBuild(line.trunk[row + 1]), isNear: isBuilt)
    }

    /// 「合」兩邊接到中間那兩條：學會了是實線，兩邊都蓋好（開了）是金色，其他是灰的。
    static func join(_ join: TreeJoinCell) -> TreeRopeLook {
        look(isOn: join.state == .done, isNear: join.state == .open)
    }

    /// 一條線切成幾段實心的（沿著線的方向，從哪到哪）。實線一段到底；
    /// 虛線畫 dashOn 格、空 dashOff 格，從頭排起，fromEnd 是從尾巴排起（往下那一條：整段的貼著下一棟）。
    /// 另一頭放不下整段就切短。短於 ropeMin 不畫。
    static func bits(
        length: CGFloat,
        isSolid: Bool,
        fromEnd: Bool = false
    ) -> [ClosedRange<CGFloat>] {
        guard length >= Tokens.PixelTree.ropeMin else { return [] }
        guard !isSolid else { return [0 ... length] }
        let filled = Tokens.Pixel.unit * CGFloat(Tokens.PixelTree.dashOn)
        let step = filled + Tokens.Pixel.unit * CGFloat(Tokens.PixelTree.dashOff)
        var out: [ClosedRange<CGFloat>] = []
        var from: CGFloat = 0
        while from < length {
            let upto = min(from + filled, length)
            let low = fromEnd ? length - upto : from
            let high = fromEnd ? length - from : upto
            out.append(low ... high)
            from += step
        }
        return out
    }

    private static func look(isOn: Bool, isNear: Bool) -> TreeRopeLook {
        if isOn {
            return .lit
        }
        return isNear ? .near : .far
    }

    /// 下一棟會蓋了（學了、在蓋、蓋好）：往下那一條就是實線。
    private static func canBuild(_ cell: TreeCell) -> Bool {
        let state = TreeAsk.state(cell)
        return state == .learned || state == .site || state == .built
    }
}

/// 一條連線的輪廓：照 TreeRopes.bits 切成幾個長方形。橫的佔滿寬、直的佔滿高。
struct TreeRopeShape: Shape {
    var isSolid: Bool
    var isDown: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let length = isDown ? rect.height : rect.width
        for bit in TreeRopes.bits(length: length, isSolid: isSolid, fromEnd: isDown) {
            let long = bit.upperBound - bit.lowerBound
            let spot = isDown
                ? CGPoint(x: rect.minX, y: rect.minY + bit.lowerBound)
                : CGPoint(x: rect.minX + bit.lowerBound, y: rect.minY)
            let size = isDown
                ? CGSize(width: rect.width, height: long)
                : CGSize(width: long, height: rect.height)
            path.addRect(CGRect(origin: spot, size: size))
        }
        return path
    }
}

/// 一條連線：一格粗。橫的寬度由外面給（方塊與方塊中間那一段），直的有多高就畫多高。純裝飾，讀屏略過。
struct TreeRopeLine: View {
    var look: TreeRopeLook
    /// 直的（房子往下一棟）
    var isDown = false

    private var ink: Color {
        switch look {
        case .lit: Tokens.Pixel.line
        case .near: Tokens.PixelTree.ropeGold
        case .far: Tokens.PixelTree.ropeDim
        }
    }

    var body: some View {
        TreeRopeShape(isSolid: look == .lit, isDown: isDown)
            .fill(ink)
            .frame(
                width: isDown ? Tokens.Pixel.unit : nil,
                height: isDown ? nil : Tokens.Pixel.unit
            )
            .accessibilityHidden(true)
    }
}
