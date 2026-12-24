import SwiftUI

/// 「合」那一頁兩邊的一棟：要先蓋好它，中間那顆才會開。
struct PixelTreeSide: Equatable {
    var house: TreeHouse
    var name: String
    var isBuilt: Bool
}

/// 「合」的一顆兩邊各是哪一棟、蓋好沒。只讀算好的那一份（TreeShot），不碰規則。
enum PixelTreeJoin {
    /// 那個標籤被刪了（沒有那一頁）時只畫剪影，顏色用不到，隨便給一個
    private static let ghostColor = TomatoColor.red

    /// 兩邊的兩棟，照規則表的順序（犁是大地、鍛造）。
    static func sides(_ join: TreeJoinCell, in shot: TreeShot) -> [PixelTreeSide] {
        TreeTable.gods(join.kind).map { side($0, of: join, in: shot) }
    }

    /// 這位神那一邊。蓋好沒看那條線第二棟現在的狀態；找不到那條線就當還沒蓋。
    /// 自訂標籤可能有好幾個：用規則挑中的那一個（要付的、或還在等的），都沒有才拿第一個。
    static func side(_ god: TribeGod, of join: TreeJoinCell, in shot: TreeShot) -> PixelTreeSide {
        let row = TreeRule.joinRow
        let picked = Set(join.parts.keys).union(join.waits.map(\.typeId))
        let lines = shot.lines.filter { $0.stock.god == god }
        let line = lines.first { picked.contains($0.stock.id) } ?? lines.first
        let cell = line.flatMap { $0.trunk.indices.contains(row) ? $0.trunk[row] : nil }
        return PixelTreeSide(
            house: TreeHouse(god: god, tier: row + 1, color: line?.stock.color ?? ghostColor),
            name: WordsTreeNodes.name(.learn, god: god, row: row),
            isBuilt: cell?.state == .built
        )
    }
}

/// 兩邊的一棟：細線的像素框裡畫那棟房子（還沒蓋的是淡灰剪影），下面是名字與蓋好沒。
/// 蓋好的右下有勾、字是「蓋好了」，不只靠顏色分。不能點；讀屏念「水井，還沒蓋」。
/// 名字比方塊寬：排版裡只算方塊那麼寬，字往兩邊凸出去。
struct PixelTreeSideView: View {
    var side: PixelTreeSide

    var body: some View {
        VStack(spacing: Tokens.Layout.tight) {
            tile
            VStack(spacing: .zero) {
                Text(side.name)
                    .font(Tokens.PixelTree.plateFont)
                    .foregroundStyle(side.isBuilt ? Tokens.Pixel.ink : Tokens.Pixel.dimLabel)
                Text(WordsPixelTree.sideState(isBuilt: side.isBuilt))
                    .font(Tokens.PixelTree.underFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
            }
            .lineLimit(1)
            .minimumScaleFactor(Tokens.TreePage.nameShrink)
            .frame(width: Tokens.PixelTree.sideWide)
        }
        .frame(width: Tokens.PixelTree.sideOuter)
        .padding(.top, Tokens.PixelTree.sideDrop)
        .accessibilityElement(children: .combine)
    }

    private var tile: some View {
        PixelIcon(
            god: side.house.god,
            tier: side.house.tier,
            color: side.house.color,
            built: side.isBuilt,
            size: Tokens.PixelTree.sideTile
        )
        .pixelFrame(
            fill: side.isBuilt ? Tokens.Pixel.parchHi : Tokens.PixelTree.tileDim,
            unit: Tokens.Pixel.unitSmall
        )
        .overlay(alignment: .bottomTrailing) {
            if side.isBuilt {
                PixelTreeCheck()
                    .offset(x: Tokens.PixelTree.markOut, y: Tokens.PixelTree.markOut)
            }
        }
    }
}
