import SwiftUI

/// 土層上旁邊那種小鈕：上面一個圖、下面一行小字（現在的值或名字）。地窖與標籤。
/// 寬跟著系統字級放大；字放不下就縮。讀屏念的是 a11yLabel 與 a11yValue。
struct HomeDeckSquare<Icon: View>: View {
    var label: String
    var a11yLabel: String
    var a11yValue = ""
    var action: () -> Void
    @ViewBuilder var icon: Icon
    @ScaledMetric(relativeTo: .caption2) private var side = Tokens.Pixel.deckButton

    var body: some View {
        Button(action: action) {
            VStack(spacing: Tokens.Layout.tight) {
                icon
                Text(label)
                    .font(Tokens.PixelHome.deckSmallFont)
                    .lineLimit(1)
                    .minimumScaleFactor(Tokens.Home.shrink)
            }
            .frame(width: side)
            .frame(minHeight: Tokens.Pixel.deckButton)
        }
        .buttonStyle(PixelButtonStyle(look: .deck))
        .accessibilityLabel(a11yLabel)
        .accessibilityValue(a11yValue)
    }
}

/// 土層上三顆一樣寬的那種鈕：左邊小圖、右邊字。專注中的背景音、記一筆、結束。
/// tone 有給就用那個顏色畫圖與字（只有「結束」給紅字）。
struct HomeDeckWide: View {
    var glyph: PixelGlyph.Kind
    var label: String
    var a11yLabel: String
    var a11yValue = ""
    var tone: Color?
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Tokens.Layout.item) {
                PixelGlyphView(kind: glyph, size: Tokens.PixelHome.glyphSmall)
                Text(label)
                    .font(Tokens.Pixel.fontMid)
                    .lineLimit(1)
                    .minimumScaleFactor(Tokens.Home.shrink)
            }
            .foregroundStyle(tone ?? Tokens.Pixel.ink)
            .frame(maxWidth: .infinity)
            .frame(minHeight: Tokens.Pixel.deckButton)
        }
        .buttonStyle(PixelButtonStyle(look: .deck))
        .accessibilityLabel(a11yLabel)
        .accessibilityValue(a11yValue)
    }
}

/// 土層上的主按鈕：滿寬。待機的「開始」、休息的「回來了」。字放不下（測試模式那句）就縮。
struct HomeDeckMain: View {
    var label: String
    var tracking: CGFloat = .zero
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .tracking(tracking)
                .lineLimit(1)
                .minimumScaleFactor(Tokens.Home.shrink)
                .frame(maxWidth: .infinity)
                .frame(minHeight: Tokens.Pixel.deckButton)
        }
        .buttonStyle(PixelButtonStyle(look: .main))
    }
}

/// 土層左邊的「地窖」：點了往下進倉庫（GG1）。待機與休息都有；計時中與鈴響沒有這顆，進不去。
/// 收下的物資一包一包跳進來時往下壓一點（HH）。
struct HomeCellarSquare: View {
    @Environment(AppModel.self) private var model
    @Environment(TribeDesk.self) private var desk: TribeDesk?

    var body: some View {
        HomeDeckSquare(
            label: WordsCellar.cellar,
            a11yLabel: WordsCellar.cellarA11y,
            action: { model.page = .store },
            icon: { PixelGlyphView(kind: .downward) }
        )
        .offset(y: desk?.feel.cellarDips == true ? CGFloat(Tokens.Turn.cellarDip) : 0)
    }
}

/// 待機的土層：地窖、開始、標籤。背景音搬到右上那一排牌子（HomeTopPlates）。
/// 開發版在設定開了「測試模式」，開始鈕就直接開一趟幾秒的測試。
struct HomeIdleDeck: View {
    var type: TagType
    var onTag: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HomeIdleDeckRow(type: type, onStart: start, onTag: onTag)
            .modifier(IdleMark(path: \.deck))
    }

    /// 看著按下去的才演太陽下山再升起來：這一頁現在寫的東西在這裡拿，開始之後就清掉了。
    private func start(_ typeId: String?) {
        FeelCues.shared.hold(plays ? faces : nil)
        model.start(typeId: typeId)
    }

    private var plays: Bool {
        !reduceMotion && book?.isOn == true
    }

    private var faces: HomeIdleFaces {
        HomeIdleFaces(
            type: type,
            len: model.idleLen(type),
            line: model.idleLine,
            era: desk?.snapshot?.era,
            ready: desk?.snapshot?.tree.ready ?? 0,
            frames: FeelCues.shared.idle
        )
    }
}

/// 待機土層的那三顆。按開始之後照原位疊一份淡掉的也是它（HomeIdleGhost）。
/// onStart 給測試模式的標籤，平常是 nil。
struct HomeIdleDeckRow: View {
    var type: TagType
    var onStart: (String?) -> Void
    var onTag: () -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        // 跟土層那一排同樣的間距、同樣靠上（SoilDeck）
        HStack(alignment: .top, spacing: Tokens.Pixel.deckGap) {
            HomeCellarSquare()
            if model.state.settings.demo {
                HomeDeckMain(label: Words.startTest(Machine.devType.len)) {
                    onStart(Machine.devTypeId)
                }
            } else {
                HomeDeckMain(label: Words.start, tracking: Tokens.PixelHome.startTracking) {
                    onStart(nil)
                }
            }
            HomeDeckSquare(
                label: type.name,
                a11yLabel: Words.taskType,
                a11yValue: type.name,
                action: onTag
            ) {
                PixelSwatch(
                    color: Tokens.Tomato.fill(model.state.tint(of: type)),
                    size: Tokens.Pixel.swatchBig,
                    edge: Tokens.Pixel.unit
                )
            }
        }
    }
}

/// 專注中的土層：背景音、記一筆、結束，三顆一樣寬（原本上面的「結束」與下面那一排圓鈕）。
struct HomeFocusDeck: View {
    var run: FocusRun
    var onSound: () -> Void
    var onNote: () -> Void
    var onEnd: () -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        let ambience = model.state.settings.ambience
        let noted = run.notes.count + run.pings.count
        HomeDeckWide(
            glyph: .note,
            label: Words.ambienceChip(ambience),
            a11yLabel: Words.ambienceTitle,
            a11yValue: Words.ambienceKind(ambience),
            action: onSound
        )
        HomeDeckWide(
            glyph: .pencil,
            label: Words.quickNote,
            a11yLabel: Words.quickNote,
            a11yValue: noted > 0 ? Words.jotCount(noted) : "",
            action: onNote
        )
        HomeDeckWide(
            glyph: .stop,
            label: Words.endShort,
            a11yLabel: Words.endThis,
            tone: Tokens.Pixel.danger,
            action: onEnd
        )
    }
}

/// 鈴響時的土層：再做 15 分、收下、再做 30 分。一趟只准延一次，延過就只剩滿寬的主按鈕。
/// isShut：剛響那一小段整排不收點擊。三顆的位置原本是背景音、記一筆、結束，手指可能正要落下去。
struct HomeBellDeck: View {
    var run: FocusRun
    var isShut: Bool
    var onKeep: () -> Void
    var onFlow: (Int) -> Void

    var body: some View {
        BellMinutes(run: run) { late in
            HomeBellDeckRow(run: run, late: late, onKeep: onKeep, onFlow: onFlow)
        }
        .modifier(BellMark(path: \.deck))
        .allowsHitTesting(!isShut)
    }
}

/// 鈴響時土層的那幾顆。收下之後照原位疊一份淡掉的也是它（HomeBellGhost）。late 是響了幾分鐘才回來。
struct HomeBellDeckRow: View {
    var run: FocusRun
    var late: Int
    var onKeep: () -> Void
    var onFlow: (Int) -> Void

    var body: some View {
        let more = run.flowed ? [] : Params.flowMinutes
        // 跟土層那一排同樣的間距、同樣靠上（SoilDeck）
        HStack(alignment: .top, spacing: Tokens.Pixel.deckGap) {
            ForEach(more.prefix(1), id: \.self) { minutes in
                HomeDeckAgain(minutes: minutes) { onFlow(minutes) }
            }
            HomeDeckMain(label: late > 0 ? Words.keepThis : Words.keepAndRest, action: onKeep)
            ForEach(more.dropFirst(), id: \.self) { minutes in
                HomeDeckAgain(minutes: minutes) { onFlow(minutes) }
            }
        }
    }
}

/// 「再做 15 分」那種小鈕，兩行字。寬固定、不跟系統字級放大：放大的話中間的主按鈕會被擠到看不到。
struct HomeDeckAgain: View {
    var minutes: Int
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: .zero) {
                Text(WordsPixelBell.again)
                Text(Words.typeLen(Double(minutes)))
            }
            .font(Tokens.Pixel.fontMid)
            .lineLimit(1)
            .minimumScaleFactor(Tokens.Home.shrink)
            .frame(width: Tokens.Pixel.deckButton)
            .frame(minHeight: Tokens.Pixel.deckButton)
        }
        .buttonStyle(PixelButtonStyle(look: .deck))
        .dynamicTypeSize(.large)
        .accessibilityLabel(Words.flowMore(minutes))
    }
}
