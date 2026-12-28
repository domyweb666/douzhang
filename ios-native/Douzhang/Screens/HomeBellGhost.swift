import SwiftUI

/// 記下鈴響那一頁這一塊在螢幕上的框：收下之後照原位疊一份淡掉（HomeBellGhost）。
struct BellMark: ViewModifier {
    var path: WritableKeyPath<BellFrames, CGRect>

    func body(content: Content) -> some View {
        content.onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .global)
        } action: { frame in
            FeelCues.shared.bell[keyPath: path] = frame
        }
    }
}

/// 收下前那一頁寫的東西。收下之後再算會多一趟、變成別的一句，所以在收下的前一步拿。
struct BellFaces {
    var run: FocusRun
    var gain: PixelBellGain?
    var draft: String
    var late: Int
    var today: BellToday
    var frames: BellFrames
    /// 有包的趟 +N 不往下掉，跟其他的字一起在原位（拖曳是放手的地方）淡掉；沒有包的是 nil
    var token: BellToken?
    var tokenFrame = CGRect.zero

    @MainActor
    init(_ state: AppState, run: FocusRun, gain: PixelBellGain?, draft: String, now: Millis) {
        self.run = run
        self.gain = gain
        self.draft = draft
        late = Machine.lateMinutes(state, run: run, now: now)
        today = BellToday(state, run: run)
        frames = FeelCues.shared.bell
    }
}

/// 鈴響那一頁的字、「今天」那條、土層的鈕：換頁之後疊在原位淡掉，底下一開始就是新的那一頁。
/// +N 平常不在這裡，它往下掉（PixelTokenLayer）；有包的趟才跟著淡掉（faces.token）。只是畫：不收點擊、讀屏略過（HomeFeel 掛的那一層管）。
struct HomeBellGhost: View {
    var faces: BellFaces
    var turn: HomeTurn
    /// 這一層在螢幕上的左上角
    var origin: CGPoint

    var body: some View {
        let note = faces.draft.trimmingCharacters(in: .whitespacesAndNewlines)
        ZStack {
            HomeBellPlates(run: faces.run, draft: faces.draft, onNote: {})
                .modifier(spot(faces.frames.plates, .bell))
            HomeBellTitle(doing: faces.run.doing)
                .modifier(spot(faces.frames.title, .bell))
            HomeBellLines(gain: faces.gain, late: faces.late)
                .modifier(spot(faces.frames.lines, .bell))
            if let token = faces.token {
                BellTokenView(token: token)
                    .modifier(spot(faces.tokenFrame, .bell))
            }
            BellTodayCard(today: faces.today, note: faces.frames.showsNote ? note : "")
                .modifier(spot(faces.frames.today, .today))
            HomeBellDeckRow(run: faces.run, late: faces.late, onKeep: {}, onFlow: { _ in })
                .modifier(spot(faces.frames.deck, .deck))
        }
        // 字級上限跟原本那一頁一樣（HomePage）
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private func spot(_ frame: CGRect, _ part: PixelTurn.Part) -> BellGhostSpot {
        BellGhostSpot(frame: frame, origin: origin, part: part, turn: turn)
    }
}

/// 擺回原位再淡掉。沒量到框（那一塊沒出現過）就不畫。
private struct BellGhostSpot: ViewModifier {
    var frame: CGRect
    var origin: CGPoint
    var part: PixelTurn.Part
    var turn: HomeTurn

    func body(content: Content) -> some View {
        if frame.width > 0 {
            content
                .frame(width: frame.width, height: frame.height)
                .modifier(HomeTurnRun(part: part, turn: turn))
                .position(x: frame.midX - origin.x, y: frame.midY - origin.y)
        }
    }
}

/// 鈴響那一頁最上面那一排：左邊是這一趟的標籤與長度（延長過多寫「＋15」），
/// 右邊的專注筆記是計時中「聚焦」的位置。
struct HomeBellPlates: View {
    var run: FocusRun
    var draft: String
    var onNote: () -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        let type = Machine.typeOf(model.state, run.typeId)
        let tint = model.state.tint(of: type)
        let label = WordsPixelBell.tripLabel(tag: type.name, len: run.len, flow: run.flowMin)
        let isBlank = draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        HStack(spacing: Tokens.Layout.group) {
            PixelPlate {
                PixelSwatch(color: Tokens.Tomato.fill(tint))
                Text(label)
            }
            Spacer(minLength: .zero)
            PixelPlate(action: onNote, label: {
                PixelGlyphView(kind: .pencil, size: Tokens.PixelHome.glyphSmall)
                Text(Words.noteTitle)
            })
            .accessibilityLabel(Words.noteTitle)
            .accessibilityValue(isBlank ? "" : draft)
            // 先給它位子：標籤名再長也只截斷自己
            .layoutPriority(1)
        }
    }
}

/// 大數字下面那一行：物資是哪一種、收下之後倉庫有幾份；響了很久才回來，下面多一行。
/// 物資的名字上面那顆念過了。
struct HomeBellLines: View {
    var gain: PixelBellGain?
    var late: Int

    var body: some View {
        VStack(spacing: Tokens.Layout.tight) {
            if let gain {
                Text(gain.shares.count > 1
                    ? WordsPixelHome.list(gain.shares)
                    : WordsPixelBell.gainLine(gain.goods, stock: gain.stock))
                    .font(Tokens.Pixel.fontMid)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .accessibilityLabel(gain.stock.map { WordsPixelBell.stockAfter($0) } ?? "")
                    .accessibilityHidden(gain.stock == nil)
            }
            if late > 0 {
                Text(Words.rangAgo(late))
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Pixel.inkSub)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(Tokens.Bell.shrink)
    }
}
