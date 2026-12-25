import SwiftUI

/// 疊在主畫面上飛一小段就消失的東西。from 是它一開始在螢幕上的框。
struct Flight: Identifiable {
    enum Kind {
        /// 作廢的那趟：標籤色塊，大小照走完的幾成，縮小了收進口袋
        case furl(tint: TagTint, scale: CGFloat)
        /// 計時中記下的那一筆：紙條摺好飛進口袋
        case note
        /// 鈴響時拖著放開的大數字：接著往下掉出畫面
        case fall(token: BellToken)
    }

    let id = UUID()
    var kind: Kind
    var from: CGRect
}

/// 手感層疊在主畫面上的三種小動畫（12-20）：收起來的色塊、一張紙條、放手的大數字接著往下掉。
/// 都只是畫：點不到、讀屏略過，狀態在動作當下就改完了，這裡不擋任何操作；減少動態時一個都不畫。
/// 不另外震：作廢那一下、收下那一下都由 RootView 照原本的震一次。
struct HomeFeel: ViewModifier {
    /// 主畫面開著半頁：紙條等它收起來才飛，不然被半頁蓋住
    var sheetOpen: Bool

    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var flights: [Flight] = []
    /// 半頁開著時記了一筆，還沒飛
    @State private var noteWaiting = false

    func body(content: Content) -> some View {
        content
            .overlay {
                GeometryReader { proxy in
                    let stage = proxy.frame(in: .global)
                    ForEach(flights) { flight in
                        FlightView(flight: flight, stage: stage) {
                            flights.removeAll { $0.id == flight.id }
                        }
                    }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .onChange(of: model.phase, initial: true) { _, _ in catchToss() }
            .onChange(of: model.state.focusRun) { old, new in
                runChanged(from: old, into: new)
            }
            .onChange(of: sheetOpen) { _, isOpen in
                if !isOpen, noteWaiting {
                    sendNote()
                }
            }
    }

    /// 鈴響時把大數字拖下去放開，收下之後是休息：那一顆接著往下掉出畫面。
    /// 這一層鈴響時也掛著，換態那一刻接。
    private func catchToss() {
        guard model.phase == .rest, let toss = FeelCues.shared.take() else { return }
        if !reduceMotion {
            flights.append(Flight(kind: .fall(token: toss.token), from: toss.frame))
        }
    }

    /// 還在計時的那趟沒了＝作廢或停下來：色塊收起來。響了之後才收下的已經過了 endAt，不算。
    /// 同一顆多記了一筆：紙條飛進口袋；半頁還開著就等它收起來。
    private func runChanged(from old: FocusRun?, into new: FocusRun?) {
        guard let old else { return }
        let now = TimeText.nowMillis()
        if new == nil, now < old.endAt {
            sendFurl(old, now: now)
        } else if let new, new.id == old.id, Heft.jotted(new) > Heft.jotted(old) {
            noteWaiting = true
            if !sheetOpen {
                sendNote()
            }
        }
    }

    private func sendFurl(_ run: FocusRun, now: Millis) {
        let from = FeelCues.shared.ring
        guard !reduceMotion, from.width > 0 else { return }
        let progress = Grow.progress(.focus(run), now: now)
        let kind = Flight.Kind.furl(
            tint: model.state.tint(typeId: run.typeId),
            scale: CGFloat(Grow.scale(progress))
        )
        flights.append(Flight(kind: kind, from: from))
    }

    /// 紙條從計時中大時間的下緣出現：半頁在下面，蓋不到這裡。半頁開著時響了就不飛。
    private func sendNote() {
        noteWaiting = false
        let ring = FeelCues.shared.ring
        guard !reduceMotion, model.phase == .focus, ring.width > 0 else { return }
        let slip = Tokens.Heft.slip
        let from = CGRect(
            x: ring.midX - slip.width / 2,
            y: ring.maxY - slip.height / 2,
            width: slip.width,
            height: slip.height
        )
        flights.append(Flight(kind: .note, from: from))
    }
}

/// 一個在飛的東西：先在原地變樣子（色塊縮小、紙條對摺），再飛走；放手的大數字直接往下掉。
/// 收起來的色塊與紙條飛向主畫面右下角（口袋在那個方向），邊飛邊縮、淡掉。
private struct FlightView: View {
    var flight: Flight
    /// 主畫面在螢幕上的框
    var stage: CGRect
    var onDone: () -> Void

    /// 0 原樣、1 變好樣子了、2 飛走了
    @State private var step = 0

    var body: some View {
        art
            .scaleEffect(step == 2 && !isFall ? Tokens.Heft.pocketScale : 1)
            .opacity(step == 2 && !isFall ? 0 : 1)
            .position(step == 2 ? target : start)
            .task {
                if !isFall {
                    withAnimation(Tokens.Motion.change) { step = 1 }
                    try? await Task.sleep(for: .seconds(Tokens.Heft.foldTime))
                }
                withAnimation(Tokens.Motion.fly) { step = 2 }
                try? await Task.sleep(for: .seconds(Tokens.Motion.flyTime))
                onDone()
            }
    }

    private var isFall: Bool {
        if case .fall = flight.kind {
            return true
        }
        return false
    }

    /// 螢幕座標換成主畫面自己的座標。
    private var start: CGPoint {
        CGPoint(x: flight.from.midX - stage.minX, y: flight.from.midY - stage.minY)
    }

    private var target: CGPoint {
        if isFall {
            return CGPoint(x: start.x, y: stage.height + flight.from.height)
        }
        return CGPoint(x: stage.width, y: stage.height)
    }

    @ViewBuilder private var art: some View {
        switch flight.kind {
        case let .furl(tint, scale):
            PixelSwatch(
                color: Tokens.Tomato.fill(tint),
                size: flight.from.width - Tokens.Pixel.unit * 2,
                edge: Tokens.Pixel.unit
            )
            .scaleEffect(step == 0 ? scale : Tokens.Heft.furlShrink)
        case .note:
            SlipView().scaleEffect(x: 1, y: step == 0 ? 1 : Tokens.Heft.slipFold)
        case let .fall(token):
            BellTokenView(token: token)
        }
    }
}

/// 一張紙條：跟收據同一種紙（卡片色、描邊），上面兩條線當作寫了字。
private struct SlipView: View {
    var body: some View {
        let paper = RoundedRectangle(cornerRadius: Tokens.Rack.timelineRadiusWeek)
        VStack(spacing: Tokens.Layout.tight) {
            line
            line
        }
        .frame(width: Tokens.Heft.slip.width, height: Tokens.Heft.slip.height)
        .background(Tokens.Colors.card, in: paper)
        .overlay {
            paper.stroke(Tokens.Colors.fieldBorder, lineWidth: Tokens.Bell.edge)
        }
    }

    private var line: some View {
        Capsule()
            .fill(Tokens.Colors.separator)
            .frame(width: Tokens.Heft.slipLine.width, height: Tokens.Heft.slipLine.height)
    }
}
