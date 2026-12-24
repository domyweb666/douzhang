import SwiftUI

/// 鈴響頁下面那張羊皮紙的半頁（介面改版 DD4）。由上到下：這趟是哪個標籤多長與專注筆記、
/// 「這趟走完了」與那面可以往下拖的旗、換到什麼、收下之後倉庫有幾份、收據那一塊；
/// 最下面是收下與「再做」兩顆，固定在底部。上面那一段比給的高度高時自己捲。
/// 只管長相：存字、收下、延長都由 BellScreen 給的那幾個動作做。
struct PixelBellSheet: View {
    var run: FocusRun
    /// 響了幾分鐘才回來；不算久是 0
    var late: Int
    var draft: String
    var gain: PixelBellGain?
    var onNote: () -> Void
    var onKeep: () -> Void
    var onFlow: (Int) -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        let type = Machine.typeOf(model.state, run.typeId)
        let slab = PixelSlab(fill: Tokens.Pixel.parch, glint: Tokens.Pixel.parchHi)
        let flagTint = model.state.tint(typeId: run.typeId)
        VStack(spacing: .zero) {
            ScrollView {
                upper(type)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            // 那面旗可以往下拖，放開過了門檻就收下（手感層 12-20，判定與時間點都沒動）
            .modifier(BellPull(tint: flagTint, minutes: run.len, onKeep: onKeep))
            // 拖著的旗要蓋過下面那排鈕
            .zIndex(1)
            PixelBellButtons(
                keepLabel: late > 0 ? Words.keepThis : Words.keepAndRest,
                canFlow: !run.flowed,
                onKeep: onKeep,
                onFlow: onFlow
            )
        }
        .padding(.horizontal, Tokens.PixelBell.side)
        .padding(.top, Tokens.PixelBell.top)
        .padding(.bottom, Tokens.PixelBell.bottom)
        .background(slab.ignoresSafeArea(edges: .bottom))
    }

    private func upper(_ type: TagType) -> some View {
        let tint = model.state.tint(of: type)
        let label = WordsPixelBell.tripLabel(tag: type.name, len: run.len, flow: run.flowMin)
        return VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            PixelBellHead(
                label: label,
                color: Tokens.Tomato.fill(tint),
                draft: draft,
                onNote: onNote
            )
            PixelBellTitle(late: late, gain: gain, tint: tint)
            if let stock = gain?.stock {
                Text(WordsPixelBell.stockAfter(stock))
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                    .fixedSize(horizontal: false, vertical: true)
            }
            BellReceipt(state: model.state, run: run, type: type, draft: draft, onNote: onNote)
                .padding(.top, Tokens.Layout.tight)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, Tokens.Layout.group)
        // 捲動區裡的按鈕：手指一碰就收到，不先等看是不是要捲
        .background(PromptTouches())
    }
}

/// 半頁最上面那一行：左邊是標籤色的色塊、標籤名與長度，右邊開專注筆記。
/// 讀屏念的跟原本收據上那一塊一樣：「專注筆記」，寫過就接著念那句。
struct PixelBellHead: View {
    var label: String
    var color: Color
    var draft: String
    var onNote: () -> Void

    private var isBlank: Bool {
        draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        HStack(spacing: Tokens.Layout.item) {
            PixelSwatch(color: color)
            Text(label)
                .font(Tokens.Pixel.fontMid)
                .foregroundStyle(Tokens.Pixel.ink)
                .lineLimit(1)
                // 字放大時右邊那顆鈕先拿到寬度：這一行放不下就縮，不切成「…」
                .minimumScaleFactor(Tokens.Bell.shrink)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onNote) {
                HStack(spacing: Tokens.Layout.tight) {
                    PixelGlyphView(kind: .pencil, size: Tokens.PixelHome.glyphSmall)
                    Text(Words.noteTitle).lineLimit(1)
                }
            }
            .buttonStyle(PixelTextStyle())
            .accessibilityLabel(Words.noteTitle)
            .accessibilityValue(isBlank ? "" : draft)
        }
        .frame(minHeight: Tokens.Shape.tapMin)
    }
}

/// 「這趟走完了」、響了多久、換到什麼；右邊是走完那趟的旗（BellPull 拖的就是它）。
struct PixelBellTitle: View {
    var late: Int
    var gain: PixelBellGain?
    var tint: TagTint

    var body: some View {
        HStack(alignment: .center, spacing: Tokens.Layout.group) {
            VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                Text(Words.ripeTitle)
                    .font(Tokens.PixelBell.titleFont)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if late > 0 {
                    Text(Words.rangAgo(late))
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(Tokens.Pixel.inkSub)
                }
                if let gain {
                    PixelBellYield(gain: gain, color: Tokens.Tomato.fill(tint))
                        .padding(.top, Tokens.Layout.tight)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            BellFlag(tint: tint, size: Tokens.PixelBell.flag).modifier(BellFlagSlot())
        }
    }
}

/// 換到什麼那一行：點陣的「+25」、物資色的色塊、物資的名字。讀屏念成一句。
/// 點陣數字不跟系統字級放大；名字照舊會放大，放不下就縮。
struct PixelBellYield: View {
    var gain: PixelBellGain
    var color: Color

    var body: some View {
        HStack(spacing: Tokens.Layout.group) {
            PixelDigits(text: WordsPixelBell.plus(gain.amount), cell: Tokens.PixelBell.digit)
            PixelSwatch(color: color, size: Tokens.PixelBell.swatch, edge: Tokens.Pixel.unit)
            Text(WordsTribe.goodsName(gain.goods))
                .font(Tokens.PixelBell.goodsFont)
                .foregroundStyle(Tokens.Pixel.ink)
                .lineLimit(1)
                .minimumScaleFactor(Tokens.Bell.shrink)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WordsPixelBell.yieldSpoken(goods: gain.goods, amount: gain.amount))
    }
}

/// 半頁最下面那幾顆：主按鈕收下；一趟只准延一次，延過就不畫「再做」那兩顆紙鈕。
struct PixelBellButtons: View {
    var keepLabel: String
    var canFlow: Bool
    var onKeep: () -> Void
    var onFlow: (Int) -> Void

    var body: some View {
        VStack(spacing: Tokens.Layout.group) {
            PixelButton(label: keepLabel, action: onKeep)
            if canFlow {
                HStack(spacing: Tokens.Pixel.deckGap) {
                    ForEach(Params.flowMinutes, id: \.self) { minutes in
                        PixelButton(label: Words.flowMore(minutes), look: .paper, size: .mid) {
                            onFlow(minutes)
                        }
                    }
                }
            }
        }
        .minimumScaleFactor(Tokens.Bell.shrink)
    }
}
