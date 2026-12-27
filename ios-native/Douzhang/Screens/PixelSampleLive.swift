import SwiftUI

/// 樣本頁「鎖定畫面的卡片」：專注中、到了、休息完三態照實際大小畫，最下面是動態島展開大概的樣子。
/// 畫面跟擴充用的是同一份（Shared/LiveLockViews.swift、LiveViews.swift），資料是假的。
/// 那張卡在鎖定畫面上，進不了截圖走查，雲端靠這一區看版面。上面的鈕不做事。
struct PixelSampleLive: View {
    private typealias Art = Tokens.WidgetArt

    var body: some View {
        let card = sample
        PixelSampleBlock(title: WordsPixelSample.live) {
            lock(card, .focus)
            lock(card, .bell)
            lock(card, .idle)
            island(card)
        }
        .allowsHitTesting(false)
    }

    /// 假資料：預設那個標籤的一趟走了四成多、走完換 25 份。字與色碼照真的那張卡抄（LivePlan.card）。
    private var sample: LiveCard {
        let now = TimeText.nowMillis()
        let whole = Machine.start(Store.blank(), now: now).focusRun?.len ?? 0
        let passed = whole * Params.msPerMinute * Art.samplePart
        let state = Machine.start(Store.blank(), now: now - passed)
        return LivePlan.card(state, now: now, gain: Art.sampleGain)
    }

    /// 卡片上這一刻是哪一態由 shown 決定（到點後系統重畫時就是這樣換的），同一份資料畫三態。
    private func lock(_ card: LiveCard, _ shown: LiveStage) -> some View {
        LockCard(card: card, shown: shown)
            .clipShape(corner)
    }

    /// 動態島展開：真的版位是系統排的，這裡只看黑底上的字、線與開始鈕的顏色。
    private func island(_ card: LiveCard) -> some View {
        var done = card
        done.kept = Art.sampleTrips
        return VStack(spacing: LiveTokens.gap) {
            HStack(spacing: LiveTokens.gap) {
                LiveTitle(card: done, shown: .idle)
                Spacer(minLength: LiveTokens.gap)
                LiveTally(card: done, shown: .focus)
            }
            HStack(spacing: LiveTokens.gap) {
                LiveHeadline(card: done, shown: .idle)
                Spacer(minLength: LiveTokens.gap)
                LiveStartButton(card: done)
            }
        }
        .padding(LiveTokens.pad)
        .background(.black, in: corner)
    }

    private var corner: RoundedRectangle {
        RoundedRectangle(cornerRadius: WidgetTokens.sampleCorner, style: .continuous)
    }
}
