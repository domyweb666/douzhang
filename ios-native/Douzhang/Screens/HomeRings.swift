import SwiftUI

/// 番茄就是時鐘：一圈進度環圍著那顆番茄，走完一圈就熟。
/// 多大、什麼顏色由 Core/Grow.swift 算；這裡只畫。純裝飾，讀屏略過（剩多久在下面的時間）。
struct RingTomato: View {
    /// 環的直徑
    var size: CGFloat
    /// 環走了幾成（0–1）
    var progress: Double
    /// 走過那段的顏色
    var ringColor: Color
    /// 裡面那顆的顏色
    var fill: Color
    /// 裡面在長的是哪一顆；休息是 nil，畫一顆還沒長的
    var growing: FocusRun?
    /// 畫面時鐘
    var now: Millis
    /// 番茄落桌（手感層 12-20）：0＝剛按開始、番茄還在上面、底圈還沒畫；1＝落好了。平常都是 1
    var arrive: CGFloat = 1

    var body: some View {
        let done = min(1, max(0, progress))
        let line = StrokeStyle(lineWidth: Tokens.Shape.ringStroke, lineCap: .round)
        let full = size * Tokens.Shape.ringTomato
        ZStack {
            // 底圈從蒂頭（正上方）展開一圈
            Circle()
                .trim(from: 0, to: arrive)
                .stroke(Tokens.Colors.separator, lineWidth: Tokens.Shape.ringStroke)
                .rotationEffect(.degrees(Tokens.Motion.ringStart))
                .animation(Tokens.Motion.transition, value: arrive)
            Circle()
                .trim(from: 0, to: done)
                .stroke(ringColor, style: line)
                .rotationEffect(.degrees(Tokens.Motion.ringStart))
            if let growing {
                GrowingTomato(run: growing, fill: fill, size: full, now: now)
                    // 作廢時種子從這裡出發：記下這顆在螢幕上的框
                    .onGeometryChange(for: CGRect.self) { proxy in
                        proxy.frame(in: .global)
                    } action: { frame in
                        FeelCues.shared.ring = frame
                    }
                    .offset(y: (arrive - 1) * size * Tokens.Heft.dropFrom)
                    .opacity(arrive)
                    .animation(Tokens.Motion.celebrate, value: arrive)
            } else {
                TomatoView(fill: fill, size: full * CGFloat(Params.restTomatoScale))
            }
        }
        .padding(Tokens.Shape.ringStroke / 2)
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// 進度環加下面的時間與小字，放在中間那一塊的正中央。
/// 環最大 ringSize，不超過這一塊的寬，也不超過它高度的 ringRoom 成（下面要放時間）。
struct RingBlock<Below: View>: View {
    var progress: Double
    var ringColor: Color
    var fill: Color
    var growing: FocusRun?
    var now: Millis
    var time: String
    /// 時間是往下數的（「我自己決定」的休息往上數）：數字換值時往哪邊滾
    var countsDown = true
    /// 番茄落桌走到哪（RingTomato.arrive）
    var arrive: CGFloat = 1
    /// 下面的時間一定要看得到（休息畫面，卡片會把這一塊擠矮）：時間那一行多高。
    /// 環讓到剩下的高度，太小就不畫。nil＝照 ringRoom
    var clockLine: CGFloat?
    @ViewBuilder var below: Below

    var body: some View {
        GeometryReader { proxy in
            let size = ringSize(proxy.size)
            VStack(spacing: .zero) {
                if clockLine == nil || size >= Tokens.TripPage.ringLeast {
                    RingTomato(
                        size: size,
                        progress: progress,
                        ringColor: ringColor,
                        fill: fill,
                        growing: growing,
                        now: now,
                        arrive: arrive
                    )
                }
                Text(time)
                    .font(Tokens.Fonts.clockRing)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .modifier(NumberChange(value: time, countsDown: countsDown))
                    .padding(.top, Tokens.Space.m)
                below
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
    }

    private func ringSize(_ box: CGSize) -> CGFloat {
        let room = box.height * Tokens.Shape.ringRoom
        let size = min(Tokens.Shape.ringSize, box.width, room)
        guard let clockLine else { return size }
        return min(size, max(0, box.height - clockLine - Tokens.Space.m))
    }
}

/// 計時中：環和裡面那顆同一個顏色，固定綠→黃→紅、跟標籤無關（TomatoRipening.swift）；整塊點一下開記一筆。
/// 時鐘自己讀：每一拍只重算這一塊，主畫面其他東西不跟著一秒算四次（效能審查乙1）。
struct FocusRing: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    var run: FocusRun
    var onNote: () -> Void
    /// 番茄落桌演過了（手感層 12-20）。只有剛按開始的那一顆要演，其他時候一出現就在桌上
    @State private var settled = false

    var body: some View {
        let now = model.now
        let progress = Grow.progress(.focus(run), now: now)
        let ripe = Tokens.Tomato.ripening(progress)
        Button(action: onNote) {
            RingBlock(
                progress: progress,
                ringColor: ripe,
                fill: ripe,
                growing: run,
                now: now,
                time: TimeText.mmss(run.endAt - now),
                arrive: settled || reduceMotion || !isFresh(now) ? 1 : 0
            ) {
                if run.done {
                    HomeCaption(text: Words.doneEarly)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Words.quickNote)
        .accessibilityHint(Words.tapNoteHint)
        .task { await land() }
    }

    private func isFresh(_ now: Millis) -> Bool {
        Heft.justStarted(run, now: now, windowMs: Tokens.Heft.startWindowMs)
    }

    /// 按開始的瞬間：番茄落到桌上、底圈從蒂頭展開，碰到桌面那一下「咚」一聲、震一下。
    /// 計時在按下那一刻就開始了，這裡只是疊上去的動畫，不擋任何操作。
    /// 減少動態時不演位移，聲音與震動照樣。背景音開著時不出聲：那時的音訊模式不看靜音鍵。
    private func land() async {
        guard isFresh(TimeText.nowMillis()) else { return }
        settled = true
        guard scenePhase == .active else { return }
        if !reduceMotion {
            try? await Task.sleep(for: .seconds(Tokens.Heft.thudDelay))
        }
        // 還沒落到就離開這一頁（馬上結束、轉去聚焦模式）：不響
        guard !Task.isCancelled else { return }
        let settings = model.state.settings
        FeelSounds.shared.thud(volume: settings.ambience == .off ? settings.soundVolume : 0)
    }
}

/// 休息：環是藤的綠、倒數休息；裡面一顆還沒長的小青番茄。
/// 「我自己決定」的休息沒有終點，環不走、時間往上數。看資料不看設定：休息中改設定也不會卡住。
/// 時鐘自己讀，理由同 FocusRing。
struct RestRing: View {
    @Environment(AppModel.self) private var model
    var run: RestRun

    private var now: Millis {
        model.now
    }

    private var progress: Double {
        guard let endAt = run.endAt, endAt > run.restStart else { return 0 }
        return (now - run.restStart) / (endAt - run.restStart)
    }

    private var time: String {
        guard let endAt = run.endAt else { return TimeText.mmss(now - run.restStart) }
        return TimeText.mmss(endAt - now)
    }

    var body: some View {
        RingBlock(
            progress: progress,
            ringColor: Tokens.Tomato.vine.color,
            fill: Tokens.Tomato.unripe.color,
            now: now,
            time: time,
            countsDown: run.endAt != nil,
            clockLine: Tokens.TripPage.clockLine
        ) {
            EmptyView()
        }
        // 畫面上只剩時間：是不是休息，讀屏還是要念得出來
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(run.long ? Words.restLongRow : Words.rest)
        .accessibilityValue(time)
    }
}
