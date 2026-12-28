import SwiftUI

/// 「下一樣」那塊小牌的樣子（LL 規格 4.2）：亮階紙的細線像素框，那一樣的小圖加一句；蓋得起的是淺金底。
/// 首頁那一顆與開包面板下面那塊共用。只管長相：點擊、讀屏由放它的人給。
/// 字一行放不下就在「還差」後面換行，不切字；字級最大到 accessibility1。
struct GroveGoalPlate: View {
    var goal: GroveGoal
    /// 小圖畫成哪個標籤的顏色
    var color: TomatoColor

    var body: some View {
        HStack(spacing: Tokens.Cellar.goalGap) {
            if let item = goal.item {
                PixelIcon(
                    god: item.god,
                    tier: item.tier,
                    color: color,
                    built: true,
                    size: Tokens.Cellar.goalIcon
                )
            }
            line
                .font(Tokens.Cellar.goalFont)
                .foregroundStyle(Tokens.Pixel.ink)
        }
        .padding(.horizontal, Tokens.Cellar.goalPad)
        .frame(minHeight: Tokens.Cellar.goalTall)
        .pixelFrame(
            fill: goal.isReady ? Tokens.Pixel.goldSoft : Tokens.Pixel.parchHi,
            unit: Tokens.Pixel.unitSmall
        )
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private var line: some View {
        let parts = WordsPixelHome.goalParts(goal)
        return ViewThatFits(in: .horizontal) {
            Text(parts.joined())
                .lineLimit(1)
            VStack(alignment: .leading, spacing: .zero) {
                ForEach(parts, id: \.self) { part in
                    Text(part)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
