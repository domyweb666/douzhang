import SwiftUI

/// 疊在主畫面上飛一小段就消失的東西。from 是它一開始在螢幕上的框。
struct Flight: Identifiable {
    enum Kind {
        /// 作廢的那顆：那一刻的顏色與大小（全熟的幾成），縮成種子收進口袋
        case seed(fill: Color, scale: CGFloat)
        /// 計時中記下的那一筆：紙條摺好飛進口袋
        case note
        /// 鈴響頁拖著放開的那顆：接著往下掉出畫面
        case fall(tint: TagTint)
    }

    let id = UUID()
    var kind: Kind
    var from: CGRect
}

/// 手感層疊在主畫面上的三種小動畫（12-20）：收回種子、一張紙條、放手的番茄接著往下掉。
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
            .onAppear(perform: catchToss)
            .onChange(of: model.state.focusRun) { old, new in
                runChanged(from: old, into: new)
            }
            .onChange(of: sheetOpen) { _, isOpen in
                if !isOpen, noteWaiting {
                    sendNote()
                }
            }
    }

    /// 鈴響頁把番茄拖下去放開，收下之後是休息：那顆接著往下掉出畫面（休息完回待機，它才真的掉進番茄堆）。
    /// 收下之後直接回待機的不在這裡接：番茄堆自己讓它從放手的地方掉進去（JarScene.fling）。
    /// 主畫面在鈴響時整個拆掉，收下之後才掛回來：掛回來那一刻接。
    private func catchToss() {
        guard model.phase == .rest, let toss = FeelCues.shared.take() else { return }
        let from = CGRect(
            x: toss.x - toss.size / 2,
            y: toss.y - toss.size / 2,
            width: toss.size,
            height: toss.size
        )
        if !reduceMotion {
            flights.append(Flight(kind: .fall(tint: toss.tint), from: from))
        }
    }

    /// 還在計時的那顆沒了＝作廢或停下來：變回種子。響了之後才收下的不會經過這裡（那時主畫面不在）。
    /// 同一顆多記了一筆：紙條飛進口袋；半頁還開著就等它收起來。
    private func runChanged(from old: FocusRun?, into new: FocusRun?) {
        guard let old else { return }
        let now = TimeText.nowMillis()
        if new == nil, now < old.endAt {
            sendSeed(old, now: now)
        } else if let new, new.id == old.id, Heft.jotted(new) > Heft.jotted(old) {
            noteWaiting = true
            if !sheetOpen {
                sendNote()
            }
        }
    }

    private func sendSeed(_ run: FocusRun, now: Millis) {
        let from = FeelCues.shared.ring
        guard !reduceMotion, from.width > 0 else { return }
        let progress = Grow.progress(.focus(run), now: now)
        let kind = Flight.Kind.seed(
            fill: Tokens.Tomato.ripening(progress),
            scale: CGFloat(Grow.scale(progress))
        )
        flights.append(Flight(kind: kind, from: from))
    }

    /// 紙條從計時中那顆番茄的下緣出現：半頁在下面，蓋不到這裡。
    private func sendNote() {
        noteWaiting = false
        let ring = FeelCues.shared.ring
        guard !reduceMotion, model.state.focusRun != nil, ring.width > 0 else { return }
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

/// 一個在飛的東西：先在原地變樣子（番茄縮成種子、紙條對摺），再飛走；放手的番茄直接往下掉。
/// 種子與紙條飛向主畫面右下角（口袋在那個方向），邊飛邊縮、淡掉。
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
        case let .seed(fill, scale):
            ZStack {
                TomatoView(fill: fill, size: flight.from.width)
                    .scaleEffect(step == 0 ? scale : Tokens.Heft.seedShrink)
                    .opacity(step == 0 ? 1 : 0)
                SeedView().opacity(step == 0 ? 0 : 1)
            }
        case .note:
            SlipView().scaleEffect(x: 1, y: step == 0 ? 1 : Tokens.Heft.slipFold)
        case let .fall(tint):
            TomatoView(tint: tint, size: flight.from.width)
        }
    }
}

/// 一顆種子：淡褐色的橢圓，描番茄那種墨色的邊，歪一點。
private struct SeedView: View {
    var body: some View {
        Ellipse()
            .fill(Tokens.Tomato.seed.color)
            .overlay {
                Ellipse().stroke(Tokens.Tomato.ink.color, lineWidth: Tokens.Heft.seedLine)
            }
            .frame(width: Tokens.Heft.seed.width, height: Tokens.Heft.seed.height)
            .rotationEffect(.degrees(Tokens.Heft.seedTilt))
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
