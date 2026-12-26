import SwiftUI

/// 專注中天空那一塊（介面改版 DD2）：左上是標籤的牌子，右上是聚焦模式（買了完整版才有），
/// 中間是「在做什麼」那一句（點了改）、點陣的大時間（點了記一筆）、「走完換什麼」那一行、
/// 下一樣還差幾份那一顆（HomeGoalSlot，跟待機同一個位置，不可點）。
/// 進度不再是一圈環：太陽沿弧線走，畫在後面的場景裡（HomeTribeScene）。
/// 背景音、記一筆、結束在土層（HomeFocusDeck）。物資條不顯示，位子留著，地平線才跟待機一樣高。
struct HomeFocus: View {
    var run: FocusRun
    var onDoing: () -> Void
    var onNote: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var shop

    var body: some View {
        let type = Machine.typeOf(model.state, run.typeId)
        VStack(spacing: .zero) {
            // 按開始之後這兩塊淡入（HomeSunup）；「在做什麼」與大時間跟待機同一個位置，不淡
            plates(type)
                .sunup(.run)
            HomeStockSlot(isHidden: true)
            HomeDoingButton(doing: run.doing, action: onDoing)
                .padding(.top, Tokens.PixelHome.labelGap)
            HomeFocusClock(run: run, onNote: onNote)
                .padding(.top, Tokens.PixelHome.clockGap)
            VStack(spacing: Tokens.Layout.tight) {
                HomeYieldLine(type: type, len: run.len, run: run)
                if run.done {
                    HomeNote(text: Words.doneEarly)
                }
            }
            .frame(minHeight: Tokens.Shape.tapMin)
            .padding(.top, Tokens.PixelHome.clockGap)
            .sunup(.run)
            // 鈴響時這一塊還在原位撐高度（HomeRunPage 把整塊藏起來）：那一顆照樣佔著位子，
            // 響的那一刻地平線才不會跳。鈴響頁自己那一顆（還差幾份）之後就放在這個空位
            HomeGoalSlot(type: type, len: run.len, run: run)
        }
    }

    /// 左邊標籤（色塊、名字、長度，只是標示），右邊聚焦模式。
    private func plates(_ type: TagType) -> some View {
        HStack(spacing: Tokens.Layout.group) {
            PixelPlate {
                PixelSwatch(color: Tokens.Tomato.fill(model.state.tint(of: type)))
                Text(Words.tagLabel(type))
            }
            Spacer(minLength: .zero)
            if shop.allows(.zen) {
                PixelPlate(action: { model.enterZen() }, label: { Text(Words.zenShort) })
                    .accessibilityLabel(Words.zenEnter)
                    // 先給它位子：標籤名再長也只截斷自己
                    .layoutPriority(1)
            }
        }
    }
}

/// 「在做什麼」那一句：待機與專注中同一個位置、同一個樣子，點了開半頁改。
/// 沒填就寫「在做什麼」，旁邊一支筆。左邊補一樣寬的空，那句才是真的置中。
struct HomeDoingButton: View {
    var doing: String
    var action: () -> Void

    var body: some View {
        let isBlank = doing.isEmpty
        Button(action: action) {
            HStack(spacing: Tokens.Layout.item) {
                Text(isBlank ? Words.doing : doing)
                    .font(Tokens.Fonts.bodyStrong)
                    .lineLimit(1)
                PixelGlyphView(kind: .pencil, size: Tokens.PixelHome.glyphSmall)
            }
            .foregroundStyle(isBlank ? Tokens.Pixel.inkSub : Tokens.Pixel.ink)
            .padding(.leading, Tokens.PixelHome.glyphSmall + Tokens.Layout.item)
            .frame(minHeight: Tokens.Shape.tapMin)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(Words.doing)
        .accessibilityValue(doing)
    }
}

/// 專注中的大時間：點陣數字，一格 6 點，不跟系統字級放大。整塊點一下開記一筆。
/// 時鐘自己讀：每一拍只重算這一塊，主畫面其他東西不跟著一秒算四次（效能審查乙1）。
/// 剛按開始的那一趟「咚」一聲、震一下（手感層 12-20；原本配旗子落地，現在按下就響）。
struct HomeFocusClock: View {
    var run: FocusRun
    var onNote: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let time = TimeText.mmss(run.endAt - model.now)
        Button(action: onNote) {
            PixelDigits(text: time, cell: Tokens.Pixel.digitBig)
                // 作廢時收起來的東西、記下的紙條從這裡出發：記下它在螢幕上的框（HomeFeel）
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .global)
                } action: { frame in
                    FeelCues.shared.ring = HomeFocusClock.cue(frame)
                }
                .frame(minHeight: Tokens.Shape.tapMin)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Words.quickNote)
        .accessibilityValue(time)
        .accessibilityHint(Words.tapNoteHint)
        .accessibilityAddTraits(.isButton)
        .task { await land() }
    }

    /// 手感層要的那一格：大時間正中間、跟數字一樣高的正方形（原本是環裡那面旗的框）。
    static func cue(_ frame: CGRect) -> CGRect {
        CGRect(
            x: frame.midX - frame.height / 2,
            y: frame.minY,
            width: frame.height,
            height: frame.height
        )
    }

    /// 回前景、從聚焦模式回來不重演。背景音開著時不出聲：那時的音訊模式不看靜音鍵。
    private func land() async {
        let fresh = Heft.justStarted(
            run,
            now: TimeText.nowMillis(),
            windowMs: Tokens.Heft.startWindowMs
        )
        guard fresh, scenePhase == .active else { return }
        let settings = model.state.settings
        FeelSounds.shared.thud(volume: settings.ambience == .off ? settings.soundVolume : 0)
    }
}
