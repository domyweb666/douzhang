import SwiftUI

/// 「這趟為誰專注」一列裡部落那一半要用的：哪位神、這趟會換到幾份、那條線的下一樣。
/// 份數是 0（今天的物資領完了）那半句不寫；下一樣是 nil（五棟都蓋好、新手村民還在帶路）那一行不寫。
struct TagPickTribe: Equatable {
    var god: TribeGod
    var amount: Int
    var goal: TribeGoal?
}

/// 一列要寫的字：純算，畫面與讀屏拿同一份。部落關掉（tribe 是 nil）只有一趟幾分。
struct TagPickLines: Equatable {
    /// 神名；部落關掉是 nil
    var god: String?
    /// 「一趟 45 分，換穀子 45 份」
    var trip: String
    /// 「下一樣：水井，還差 200 份」；沒有下一樣是 nil
    var next: String?
    /// 整列讀屏念的一句
    var spoken: String

    init(name: String, len: Double, tribe: TagPickTribe?) {
        let goal = tribe?.goal
        god = tribe.map { WordsTribe.godName($0.god) }
        trip = WordsPixelSheet.godsTrip(
            len: len,
            goods: tribe.map { TribeRule.goods($0.god) },
            amount: tribe?.amount ?? 0
        )
        next = goal.map {
            WordsPixelSheet.godsNext(
                name: WordsTribe.buildingName($0.god, tier: $0.tier),
                lack: $0.lack
            )
        }
        spoken = WordsPixelSheet.godsSpoken(name: name, god: god, trip: trip, next: next)
    }
}

/// 「這趟為誰專注」的一列（GG3，稿子的 godRow）：色塊、名字與神名、一趟幾分換什麼、下一樣，右邊鉛筆。
/// 點左邊那一大塊＝選它；鉛筆＝改它的名字、顏色、長度。亮階紙的細線像素框，選著的線粗一階、換成主色。
/// 部落關掉（tribe 是 nil）只有色塊、名字、一趟幾分、鉛筆。字跟著系統字級放大，整列跟著長高。
struct TagPickRow: View {
    var type: TagType
    /// 這個標籤畫成什麼色（同色分深淺，AppState.tint）
    var tint: TagTint
    /// 待機時這個標籤下一趟多長
    var len: Double
    var selected: Bool
    var tribe: TagPickTribe?
    var onPick: () -> Void
    var onEdit: () -> Void

    var body: some View {
        let lines = TagPickLines(name: type.name, len: len, tribe: tribe)
        // 線算在留白裡：選著的線粗一階，整列多大、裡面的東西在哪都不變
        let edge = selected ? Tokens.Pixel.unit : Tokens.Pixel.unitSmall
        let slack = Tokens.Pixel.unit - edge
        HStack(spacing: .zero) {
            Button(action: onPick) {
                face(lines)
                    .padding(.leading, Tokens.Cellar.godsPadWide + slack)
                    .padding(.trailing, Tokens.Cellar.godsGap)
                    .padding(.vertical, Tokens.Cellar.godsPadTall + slack)
                    .contentShape(Rectangle())
            }
            .buttonStyle(FadeStyle())
            .accessibilityLabel(lines.spoken)
            .accessibilityAddTraits(selected ? .isSelected : [])
            pencil.padding(.trailing, Tokens.Cellar.godsPadWide + slack)
        }
        .pixelFrame(fill: Tokens.Pixel.parchHi, unit: edge)
        .overlay {
            // 選著的：沿著像素框的輪廓往內描一圈主色，蓋住原本的線
            if selected {
                PixelFrameShape()
                    .strokeBorder(Tokens.Pixel.main, lineWidth: Tokens.Pixel.unit)
                    .allowsHitTesting(false)
            }
        }
    }

    private func face(_ lines: TagPickLines) -> some View {
        HStack(spacing: Tokens.Cellar.godsGap) {
            PixelSwatch(
                color: Tokens.Tomato.fill(tint),
                size: Tokens.Pixel.swatchBig,
                edge: Tokens.Pixel.unit
            )
            VStack(alignment: .leading, spacing: Tokens.Cellar.godsLineGap) {
                title(god: lines.god)
                Text(lines.trip)
                    .font(Tokens.Cellar.godsTripFont)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let goal = tribe?.goal, let next = lines.next {
                    nextLine(goal, text: next)
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: Tokens.Shape.tapMin)
    }

    /// 名字後面接神名；一行放不下（名字長、字放大）神名換到下一行。部落關掉只有名字。
    @ViewBuilder
    private func title(god: String?) -> some View {
        let name = Text(type.name)
            .font(Tokens.Cellar.godsNameFont)
            .foregroundStyle(Tokens.Pixel.ink)
        if let god {
            let deity = Text(god)
                .font(Tokens.Cellar.godsGodFont)
                .foregroundStyle(Tokens.Pixel.inkSub)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: Tokens.Cellar.godsNameGap) {
                    name.lineLimit(1)
                    deity.lineLimit(1)
                }
                VStack(alignment: .leading, spacing: Tokens.Cellar.godsLineGap) {
                    name.fixedSize(horizontal: false, vertical: true)
                    deity
                }
            }
        } else {
            name.fixedSize(horizontal: false, vertical: true)
        }
    }

    /// 下一樣那一行：那一棟的小圖加一句。
    private func nextLine(_ goal: TribeGoal, text: String) -> some View {
        HStack(spacing: Tokens.Cellar.godsNextGap) {
            PixelIcon(
                god: goal.god,
                tier: goal.tier,
                color: type.color,
                built: true,
                size: Tokens.Cellar.godsIcon
            )
            Text(text)
                .font(Tokens.Cellar.godsNextFont)
                .foregroundStyle(Tokens.Pixel.inkSub)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// 鉛筆：畫得小，按得到的範圍是 44 點見方。
    private var pencil: some View {
        Button(action: onEdit) {
            PixelGlyphView(kind: .pencil, size: Tokens.Cellar.godsPencil)
                .foregroundStyle(Tokens.Pixel.ink)
                .frame(width: Tokens.Shape.tapMin, height: Tokens.Shape.tapMin)
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(WordsPixelSheet.godsEdit(type.name))
    }
}
