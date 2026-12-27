import ActivityKit
import SwiftUI
import WidgetKit

/// 擴充裡有三樣：鎖定畫面與動態島那張卡、桌面的小工具、鎖定畫面的小工具（後兩樣在 TribeWidgets.swift）。
@main
struct LiveBundle: WidgetBundle {
    var body: some Widget {
        FocusLive()
        TribeToday()
        TribeLock()
    }
}

/// 從開始一顆一路活到休息完的那張卡。四態（計時中、熟了、休息中、休息完）由 app 算好放進 LiveCard；
/// app 不在前景時，到點那一刻靠 staleDate 讓系統重畫，LiveCard.shown 自己換成下一態。
/// 點卡片本身打開 app（系統預設），開始鈕在休息完才出現。
/// 畫面在 Shared/LiveLockViews.swift、LiveViews.swift（app 的樣本頁也畫同一份）。
struct FocusLive: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusActivity.self) { context in
            LockCard(card: context.state, shown: Self.shown(context))
                // 底色畫在卡片自己身上（LockCard）；系統那一層也設同一個固定的顏色
                .activityBackgroundTint(LiveTokens.night)
                .activitySystemActionForegroundColor(LiveTokens.ink)
        } dynamicIsland: { context in
            Self.island(context.state, shown: Self.shown(context))
        }
    }

    private static func shown(_ context: ActivityViewContext<FocusActivity>) -> LiveStage {
        context.state.shown(at: .now, isStale: context.isStale)
    }

    /// 靈動島的底永遠是黑的：字與線用鎖定畫面那張卡同一組固定的顏色。
    private static func island(_ card: LiveCard, shown: LiveStage) -> DynamicIsland {
        DynamicIsland {
            DynamicIslandExpandedRegion(.leading) {
                LiveTitle(card: card, shown: shown)
            }
            DynamicIslandExpandedRegion(.trailing) {
                LiveTally(card: card, shown: shown)
            }
            DynamicIslandExpandedRegion(.bottom) {
                HStack(spacing: LiveTokens.gap) {
                    LiveHeadline(card: card, shown: shown)
                    Spacer(minLength: LiveTokens.gap)
                    if card.startsFrom(shown) {
                        LiveStartButton(card: card)
                    }
                }
            }
        } compactLeading: {
            compactSwatch(card)
        } compactTrailing: {
            LiveCompactTime(card: card, shown: shown)
        } minimal: {
            compactSwatch(card)
        }
    }

    /// 縮起來時左邊、最小那顆圓裡的色塊
    private static func compactSwatch(_ card: LiveCard) -> some View {
        LiveSwatch(card: card, size: LiveTokens.swatchCompact)
    }
}
