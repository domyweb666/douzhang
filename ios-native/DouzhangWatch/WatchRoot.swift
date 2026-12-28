import SwiftUI

/// 錶的唯一一頁：照手機最後傳來的狀態與現在幾點，畫待機、計時中、響了、休息中。
struct WatchRoot: View {
    @Environment(WristPhone.self) private var phone
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.isLuminanceReduced) private var isDim

    var body: some View {
        TimelineView(.periodic(from: beginning, by: pace)) { context in
            let time = context.date.timeIntervalSince1970 * WristLimit.msPerSecond
            WatchPage(face: WristFace.now(phone.card, at: time), time: time, isDim: isDim)
        }
        .background(WatchTokens.night.ignoresSafeArea())
        .modifier(WatchShotType())
        // 到點那一下由這裡數，不靠畫面重畫：差半秒手就感覺得到
        .task(id: Watching(isActive: scenePhase == .active, note: phone.note)) {
            guard scenePhase == .active else { return }
            while let left = phone.untilEnd() {
                try? await Task.sleep(for: .seconds(left))
                if Task.isCancelled {
                    return
                }
                phone.arrived()
            }
        }
        .onChange(of: scenePhase) { _, next in
            if next == .active {
                phone.look()
            }
        }
    }

    private struct Watching: Equatable {
        var isActive: Bool
        var note: WristNote?
    }

    /// 秒從這一段開始那一刻數起，跳秒的時候跟手機對得上
    private var beginning: Date {
        let start = phone.card?.span?.startAt ?? 0
        return Date(timeIntervalSince1970: start / WristLimit.msPerSecond)
    }

    private var pace: Double {
        phone.card?.span?.endAt == nil ? WatchTokens.slowPace : WatchTokens.pace
    }
}

/// 一面的內容。放得下就不捲；字開很大放不下才能捲，不切字。
struct WatchPage: View {
    let face: WristFace
    let time: Millis
    let isDim: Bool

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, WatchTokens.side)
    }

    @ViewBuilder private var content: some View {
        switch face {
        case .empty: WatchTold(title: WristWords.firstOpen, detail: nil)
        case .locked: WatchTold(title: WristWords.fullName, detail: WristWords.fullWhere)
        case .idle: WatchIdle(face: face)
        case let .focus(span): WatchFocus(span: span, time: time, isDim: isDim)
        case .bell: WatchBell(face: face, time: time)
        case let .rest(span): WatchRest(face: face, span: span, time: time, isDim: isDim)
        }
    }
}

/// 只說一件事的那兩頁：還沒跟手機說過話、沒有完整版。
struct WatchTold: View {
    let title: String
    let detail: String?

    var body: some View {
        VStack(spacing: WatchTokens.gap) {
            WatchSprite(rows: LogoFireGrid.lit, cell: WatchTokens.fire)
            Text(title)
                .font(WatchTokens.tag)
                .foregroundStyle(WatchTokens.ink)
            if let detail {
                Text(detail)
                    .font(WatchTokens.note)
                    .foregroundStyle(WatchTokens.inkSub)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
