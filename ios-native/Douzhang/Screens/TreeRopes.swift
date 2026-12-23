import SwiftUI

/// 一條連線：從哪到哪、畫成哪一種。
struct TreeRope: Equatable {
    /// 點亮了（實線、主題色）、那一排的房子蓋好了還沒點（金色虛線）、還沒輪到（灰色虛線）
    enum Look {
        case lit, near, far
    }

    var start: CGPoint
    var end: CGPoint
    var look: Look
}

/// 格子後面的連線：房子往下一棟、房子往左右各一條。形狀（實線、虛線）與顏色都分。
/// 位置照 TreeGrid 的排法算：三欄等寬、每排 tall 高、方塊貼著每排的上緣。讀屏略過。
struct TreeRopes: View {
    var line: TreeLine
    var tall: CGFloat
    @ScaledMetric(relativeTo: .caption) private var labels = Tokens.TreePage.labels

    private static let columns: CGFloat = 3

    var body: some View {
        // 顏色在外面先拿：換主題、換深淺時這一層才會重畫
        let inks: [TreeRope.Look: Color] = [
            .lit: Tokens.Colors.accent,
            .near: Tokens.TreePage.gold,
            .far: Tokens.TreePage.dimEdge,
        ]
        let room = labels
        return Canvas { context, size in
            for rope in TreeRopes.ropes(line, width: size.width, tall: tall, labels: room) {
                var path = Path()
                path.move(to: rope.start)
                path.addLine(to: rope.end)
                let ink = inks[rope.look] ?? Tokens.TreePage.dimEdge
                context.stroke(path, with: .color(ink), style: TreeRopes.style(rope.look))
            }
        }
        .accessibilityHidden(true)
    }

    static func style(_ look: TreeRope.Look) -> StrokeStyle {
        StrokeStyle(
            lineWidth: Tokens.TreePage.rope,
            lineCap: .round,
            dash: look == .lit ? [] : Tokens.TreePage.ropeDash
        )
    }

    /// 全部的連線。labels 是名字與小字兩行的高度：往下那一條從字的下面開始。
    static func ropes(
        _ line: TreeLine,
        width: CGFloat,
        tall: CGFloat,
        labels: CGFloat
    ) -> [TreeRope] {
        let third = width / columns
        let reach = Tokens.TreePage.node / 2 + Tokens.TreePage.ropeGap
        var out: [TreeRope] = []
        for row in line.trunk.indices {
            let top = tall * CGFloat(row) + Tokens.TreePage.rowPad
            let middle = top + Tokens.TreePage.node / 2
            let isBuilt = line.trunk[row].state == .built
            let sides = [(line.tech, 0), (line.rite, 1)]
            for (cells, column) in sides where cells.indices.contains(row) {
                // 技術在左邊那一格與中間之間，祭典在中間與右邊之間
                let left = third / 2 + third * CGFloat(column) + reach
                out.append(TreeRope(
                    start: CGPoint(x: left, y: middle),
                    end: CGPoint(x: left + third - reach * 2, y: middle),
                    look: look(isOn: cells[row].state == .done, isNear: isBuilt)
                ))
            }
            guard line.trunk.indices.contains(row + 1) else { continue }
            let from = top + Tokens.TreePage.node + labels + Tokens.TreePage.ropeGap
            let end = top + tall - Tokens.TreePage.ropeGap
            // 排得很擠時字的下面沒有空：這一條就不畫
            guard end - from >= Tokens.TreePage.ropeMin else { continue }
            out.append(TreeRope(
                start: CGPoint(x: width / 2, y: from),
                end: CGPoint(x: width / 2, y: end),
                look: look(isOn: canBuild(line.trunk[row + 1]), isNear: isBuilt)
            ))
        }
        return out
    }

    private static func look(isOn: Bool, isNear: Bool) -> TreeRope.Look {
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
