import SwiftUI

/// 現在選著的標籤與它帶的物資。
struct GroveTag: Equatable {
    var name: String
    var goods: TribeGoods
}

/// 「下一樣」那張卡要寫什麼。
struct GroveNextLook: Equatable {
    /// 是哪一樣；不釘、都蓋好了是 nil
    struct Thing: Equatable {
        var item: GroveItem
        var name: String
        var color: TomatoColor
        /// 以前的工地蓋到幾成
        var share: Double?
        var needs: [GroveNeedLook]
    }

    /// 右上那顆字鈕：按了寫進釘的那一欄
    struct Move: Equatable {
        var label: String
        var pin: String
    }

    var title: String
    var thing: Thing?
    var move: Move?

    static func make(_ shot: TribeSnapshot, tag: GroveTag) -> GroveNextLook {
        let next = shot.grove.next
        let off = Move(label: WordsGrove.off, pin: "")
        let letPick = Move(label: WordsGrove.letPick, pin: GrovePin.auto)
        switch next.how {
        case .own:
            return GroveNextLook(title: WordsGrove.own, thing: thing(next, in: shot), move: off)
        case .auto:
            return GroveNextLook(title: WordsGrove.auto, thing: thing(next, in: shot), move: off)
        case .off:
            let line = WordsGrove.offLine(tag.name, goods: tag.goods)
            return GroveNextLook(title: line, move: letPick)
        case .done:
            return GroveNextLook(title: WordsGrove.allDone)
        }
    }

    private static func thing(_ next: GroveNext, in shot: TribeSnapshot) -> Thing? {
        guard let item = next.item, let cell = shot.grove.cell(item) else { return nil }
        let look = GroveLook.cell(cell, shot: shot, picked: nil)
        return Thing(
            item: item,
            name: look.name,
            color: look.color,
            share: look.share,
            needs: GroveNeedLook.list(need: next.need, lack: next.lack)
        )
    }
}

/// 最上面那張「下一樣」：誰挑的、哪一樣、兩種物資還差多少。三秒內要看得懂的就是這一張。
struct GroveNextCard: View {
    var look: GroveNextLook
    var onPin: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: .zero) {
            top
            if let thing = look.thing {
                VStack(alignment: .leading, spacing: Tokens.Layout.item) {
                    HStack(spacing: Tokens.Layout.item) {
                        icon(thing)
                        Text(thing.name)
                            .font(Tokens.GrovePage.nameBig)
                            .foregroundStyle(Tokens.Pixel.ink)
                    }
                    GroveNeeds(needs: thing.needs)
                }
                .accessibilityElement(children: .combine)
                .padding(.bottom, Tokens.GrovePage.nextPad)
            }
        }
        .padding(.horizontal, Tokens.GrovePage.nextPad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pixelFrame(fill: Tokens.Pixel.parchHi)
    }

    /// 左邊一句、右邊字鈕；放不下（不釘那句比較長）就上下排。
    private var top: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Tokens.Layout.item) {
                title.lineLimit(1)
                Spacer(minLength: .zero)
                move
            }
            VStack(alignment: .leading, spacing: .zero) {
                title
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Tokens.GrovePage.nextPad)
                move
            }
        }
        .frame(minHeight: Tokens.Shape.tapMin)
    }

    private var title: some View {
        Text(look.title)
            .font(Tokens.Fonts.chipSmall)
            .foregroundStyle(Tokens.Pixel.inkSub)
    }

    @ViewBuilder private var move: some View {
        if let next = look.move {
            GroveWordButton(label: next.label) { onPin(next.pin) }
        }
    }

    @ViewBuilder
    private func icon(_ thing: GroveNextLook.Thing) -> some View {
        if let share = thing.share {
            PixelRise(
                god: thing.item.god,
                tier: thing.item.tier,
                color: thing.color,
                share: share,
                size: Tokens.GrovePage.icon
            )
        } else {
            PixelIcon(
                god: thing.item.god,
                tier: thing.item.tier,
                color: thing.color,
                built: true,
                size: Tokens.GrovePage.icon
            )
        }
    }
}

/// 「不釘」「讓村民挑」「收起」：底下一條線的字鈕，靠邊的那一側不留白，點得到的範圍至少 44 點。
struct GroveWordButton: View {
    var label: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(Tokens.Pixel.fontMid)
                .foregroundStyle(Tokens.Pixel.ink)
                .underline()
                .lineLimit(1)
                .frame(
                    minWidth: Tokens.Shape.tapMin,
                    minHeight: Tokens.Shape.tapMin,
                    alignment: .trailing
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
    }
}

/// 兩種物資的進度條，一種一行、條對齊；放不下（字放大）就字一行、條一行。
struct GroveNeeds: View {
    var needs: [GroveNeedLook]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            Grid(
                horizontalSpacing: Tokens.Layout.item,
                verticalSpacing: Tokens.Layout.item
            ) {
                ForEach(needs) { need in
                    GridRow {
                        name(need).gridColumnAlignment(.leading)
                        bar(need)
                        tail(need).gridColumnAlignment(.trailing)
                    }
                }
            }
            VStack(spacing: Tokens.Layout.item) {
                ForEach(needs) { need in
                    VStack(spacing: Tokens.Layout.tight) {
                        HStack(spacing: Tokens.Layout.item) {
                            name(need)
                            Spacer(minLength: .zero)
                            tail(need)
                        }
                        bar(need)
                    }
                }
            }
        }
    }

    private func name(_ need: GroveNeedLook) -> some View {
        HStack(spacing: Tokens.Layout.tight) {
            PixelSwatch(color: Tokens.Goods.fill(need.goods), size: Tokens.GrovePage.swatch)
            Text(need.name)
                .font(Tokens.GrovePage.barFont)
                .foregroundStyle(Tokens.Pixel.ink)
                .fixedSize()
        }
    }

    private func tail(_ need: GroveNeedLook) -> some View {
        Text(need.tail)
            .font(Tokens.GrovePage.barFont)
            .monospacedDigit()
            .foregroundStyle(Tokens.Pixel.ink)
            .fixedSize()
    }

    private func bar(_ need: GroveNeedLook) -> some View {
        GroveBar(color: Tokens.Goods.fill(need.goods), share: need.share)
            .frame(minWidth: Tokens.GrovePage.barLeast, idealWidth: Tokens.GrovePage.barLeast)
            .frame(maxWidth: .infinity)
    }
}

/// 一條進度：裝到哪裡再畫一條線，淡的物資色才看得出停在哪。純裝飾，旁邊有字。
private struct GroveBar: View {
    var color: Color
    var share: Double

    var body: some View {
        ZStack {
            Tokens.Pixel.parchLo
            GroveBarFill(share: share, mark: Tokens.GrovePage.barMark).fill(Tokens.Pixel.line)
            GroveBarFill(share: share, mark: .zero).fill(color)
        }
        .frame(height: Tokens.GrovePage.barTall)
        .padding(Tokens.Pixel.unitSmall)
        .background(Tokens.Pixel.line)
        .accessibilityHidden(true)
    }
}

/// 從左邊裝到 share；mark 是多出去的那條線。空的什麼都不畫，滿的蓋住整條。
private struct GroveBarFill: Shape {
    var share: Double
    var mark: CGFloat

    func path(in rect: CGRect) -> Path {
        guard share > 0 else { return Path() }
        let wide = (rect.width * min(1, share)).rounded()
        var room = rect
        room.size.width = min(rect.width, max(1, wide) + mark)
        return Path(room)
    }
}
