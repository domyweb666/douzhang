import SwiftUI

private typealias Art = Tokens.SackPanel

/// 開包（KK）：收下有包的那一趟，蓋在天空與場景上面、土層與最上面那一排（牌子、物資條）下面。
/// 框要跟 HomeTribeScene 一樣大一樣位置：格子照收下那一刻的場景算（SackPlace.stage）。
/// 每一格只看時刻畫，時鐘只在演的那幾秒開；面板停著時不重畫，淡掉之後這一層是空的、不擋任何東西，
/// 不過還是要靠拿著 play 的人在 play.gone 把它拿掉。讀屏略過：同一件事休息那一行會念。
struct SackLayer: View {
    var play: SackPlay
    /// 點了場景任何地方：演到一半跳到結果、停著就收（SackPlay.tapped）
    var onTap: () -> Void = {}

    private enum Step {
        case playing, resting, leaving, gone
    }

    @State private var step = Step.playing
    @State private var book = SackRayBook()

    var body: some View {
        // 每一顆飛去哪先排好一次，不在每一格重排
        let sparks = SackSparks(play.plan, place: play.place)
        return ZStack {
            if step != .gone {
                TimelineView(.animation(paused: isPaused)) { timeline in
                    SackScene(
                        play: play,
                        sparks: sparks,
                        book: book,
                        time: time(timeline.date)
                    )
                }
                .contentShape(Rectangle())
                .onTapGesture(perform: onTap)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityHidden(true)
        .task(id: play) { await follow() }
    }

    private var isPaused: Bool {
        play.hold != nil || step == .resting
    }

    /// 停著的時候 TimelineView 的時刻留在最後一格之前：直接用演完的那一刻
    private func time(_ date: Date) -> Double {
        step == .resting ? play.rests : date.timeIntervalSinceReferenceDate
    }

    private func follow() async {
        step = .playing
        guard play.hold == nil else { return }
        let steps: [(Double, Step)] = [
            (play.rests, .resting), (play.closes, .leaving), (play.gone, .gone),
        ]
        for (moment, next) in steps {
            let left = moment - Date.now.timeIntervalSinceReferenceDate
            if left > 0 {
                try? await Task.sleep(for: .seconds(left))
            }
            guard !Task.isCancelled else { return }
            step = next
        }
    }
}

/// 開包的一格：暗天、光與碎片、面板、字母、稀有的東西、閃白，由下往上疊，整個一起震。
private struct SackScene: View {
    let play: SackPlay
    let sparks: SackSparks
    let book: SackRayBook
    let time: Double

    @Environment(\.colorScheme) private var colorScheme
    /// 字母與稀有的東西要飛到面板的哪裡：面板排好量一次（面板自己的座標）
    @State private var slot = CGPoint.zero
    @State private var pocket = CGPoint.zero

    var body: some View {
        let past = play.past(time)
        let plan = play.plan
        // 定格不震
        let jolt = plan.jolt(at: play.hold == nil ? past : plan.last)
        return ZStack(alignment: .topLeading) {
            wash(Tokens.Sack.night, plan.dim(at: past))
            canvas(past)
            panel(past)
            // 換頁時這一層會重建，面板還沒量好的那一格先不畫，不然會在角落閃一下
            if let mark = plan.mark(at: past), mark.share == 0 || slot != .zero {
                letter(mark)
            }
            if let prize = plan.prize(at: past), prize.share == 0 || pocket != .zero {
                SackPrizeTile(prize: prize)
                    .position(spot(from: rareSpot, into: pocket, share: prize.share))
            }
            wash(Tokens.Sack.white, plan.flash(at: past))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .offset(x: jolt.x, y: jolt.y)
        .opacity(play.fade(time))
    }

    /// 蓋滿整層的一塊顏色；多鋪一圈，震的時候邊緣不會露出來
    private func wash(_ tone: TintPair, _ share: Double) -> some View {
        tone.color
            .opacity(share)
            .padding(-CGFloat(Tokens.Sack.joltMost))
    }

    private func canvas(_ past: Double) -> some View {
        let painter = SackPainter(
            place: play.place,
            glares: [
                glare(play.plan.rays(at: past), row: play.place.core),
                glare(play.plan.rareRays(at: past), row: play.place.rareRow),
            ].compactMap { $0 },
            sparks: sparks.list(at: past),
            bag: play.plan.cue.isStill ? nil : play.plan.bag(at: past, seat: play.place.seat),
            goods: Tokens.Tomato.fill(play.color),
            dark: colorScheme == .dark
        )
        return Canvas { context, _ in
            painter.draw(&context)
        }
    }

    private func glare(_ rays: SackRays?, row: Int) -> SackGlare? {
        guard let rays else { return nil }
        let stage = play.place.stage
        return SackGlare(
            image: book.image(rays.look, x: stage.cols / 2, y: row, stage: stage),
            ring: rays.ring,
            tone: Tokens.Sack.tones[rays.look.level],
            row: row
        )
    }

    // MARK: 面板

    private var origin: CGPoint {
        let wide = Art.wide + Tokens.Pixel.unit * 2
        let gap = play.plan.rare == nil ? Art.top : Art.topRare
        return CGPoint(
            x: ((CGFloat(play.place.stage.width) - wide) / 2).rounded(),
            y: CGFloat(play.place.top - play.place.stage.top) + gap
        )
    }

    private func panel(_ past: Double) -> some View {
        let plan = play.plan
        let share = plan.shown(at: past)
        let look = SackPanelLook(
            title: WordsSack.title(tag: play.tagName, minutes: play.minutes),
            minutes: play.minutes,
            color: play.color,
            cue: plan.cue,
            sure: play.sure,
            more: play.more,
            counts: plan.counts(at: past),
            goal: play.goal,
            baseShown: plan.baseShown(at: past),
            extraShown: plan.extraShown(at: past),
            rareShown: plan.rareShown(at: past),
            goalShown: plan.goalShown(at: past)
        )
        return SackPanel(look: look, slot: $slot, pocket: $pocket)
            .equatable()
            .offset(x: origin.x, y: origin.y + CGFloat((1 - share) * Tokens.SackFx.panelRise))
            .opacity(share)
    }

    // MARK: 字母與稀有的東西

    private func letter(_ mark: SackMark) -> some View {
        let place = play.place
        let row = Double(place.line - Tokens.Sack.markLift)
        let from = CGPoint(x: CGFloat(place.midX), y: CGFloat(place.y(row: row)))
        return SackLetterTile(grade: play.plan.cue.grade)
            .scaleEffect(CGFloat(mark.grow))
            .opacity(mark.fade)
            .position(spot(from: from, into: slot, share: mark.share))
    }

    private var rareSpot: CGPoint {
        let place = play.place
        return CGPoint(
            x: CGFloat(place.midX),
            y: CGFloat(place.y(row: Double(place.rareRow) + 0.5))
        )
    }

    /// 從場景的一點往面板裡的一點走 share 成
    private func spot(from: CGPoint, into inside: CGPoint, share: Double) -> CGPoint {
        let goal = CGPoint(x: origin.x + inside.x, y: origin.y + inside.y)
        let part = CGFloat(share)
        return CGPoint(
            x: from.x + (goal.x - from.x) * part,
            y: from.y + (goal.y - from.y) * part
        )
    }
}
