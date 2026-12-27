import AppIntents
import SwiftUI

/// 動態島用的幾塊（展開、縮起來、最小）與兩邊共用的標籤那一行、色塊。鎖定畫面那張卡在 LiveLockViews.swift。
/// 顏色跟那張卡同一組（LiveTokens，固定，不跟深淺色換）。shown 是這一刻該畫的那一態（LiveCard.shown）。

/// 色塊＋標籤名，後面接這一態那一行。
struct LiveTitle: View {
    let card: LiveCard
    let shown: LiveStage
    /// 鎖定畫面那張卡寫得比較長（LiveCard.lockNote）；沒給是動態島那一句（休息中、休息完了）
    var note: String?

    var body: some View {
        let tail = note ?? card.note(for: shown)
        HStack(spacing: LiveTokens.tagGap) {
            LiveSwatch(card: card, size: LiveTokens.swatchSmall)
            Text(card.name)
                .font(LiveTokens.small)
                .foregroundStyle(LiveTokens.ink)
            if !tail.isEmpty {
                Text(tail)
                    .font(LiveTokens.smallSoft)
                    .foregroundStyle(LiveTokens.inkSub)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(LiveTokens.smallestScale)
        .accessibilityElement(children: .combine)
    }
}

/// 動態島展開時的大字：倒數由系統自己走（不用每秒推）；不倒數的時候寫到了、休息中、一趟多長。
struct LiveHeadline: View {
    let card: LiveCard
    let shown: LiveStage

    var body: some View {
        Group {
            if let range = card.timerRange(for: shown) {
                Text(timerInterval: range, countsDown: true)
            } else {
                Text(card.headline(for: shown))
            }
        }
        .font(LiveTokens.big)
        .foregroundStyle(LiveTokens.ink)
        .lineLimit(1)
        .minimumScaleFactor(LiveTokens.smallestScale)
    }
}

/// 動態島展開時右上那一排：今天收了幾趟（0 不寫）、一趟多長（待機時大字已經是長度，不重寫）。
struct LiveTally: View {
    let card: LiveCard
    let shown: LiveStage

    var body: some View {
        HStack(spacing: LiveTokens.gap) {
            if card.kept > 0 {
                HStack(spacing: LiveTokens.tight) {
                    LiveSwatch(card: card, size: LiveTokens.swatchSmall)
                    Text(card.kept, format: .number)
                }
            }
            if shown != .idle {
                Text(card.lenText)
            }
        }
        .font(LiveTokens.row)
        .foregroundStyle(LiveTokens.inkSub)
        .lineLimit(1)
    }
}

/// 動態島展開時的開始鈕：同一個標籤開始下一趟，在 app 的行程裡跑（StartNextIntent）。
struct LiveStartButton: View {
    let card: LiveCard

    var body: some View {
        Button(intent: StartNextIntent(typeId: card.typeId)) {
            Text(card.words.start)
                .font(LiveTokens.button)
                .foregroundStyle(LiveTokens.onGold)
                .padding(.horizontal, LiveTokens.pillWide)
                .padding(.vertical, LiveTokens.pillTall)
                .background(LiveTokens.gold, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// 靈動島縮起來時右邊：倒數，或不倒數時那兩個字。系統的倒數字會撐滿能用的寬度，
/// 先放一串看不見、一樣寬的字佔位置，倒數疊在上面（照米說）。
struct LiveCompactTime: View {
    let card: LiveCard
    let shown: LiveStage

    var body: some View {
        if let range = card.timerRange(for: shown) {
            Text(card.timerTemplate)
                .hidden()
                .overlay(alignment: .trailing) {
                    Text(timerInterval: range, countsDown: true)
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(LiveTokens.ink)
                }
                .font(LiveTokens.small)
                .monospacedDigit()
                .lineLimit(1)
        } else {
            Text(card.headline(for: shown))
                .font(LiveTokens.small)
                .foregroundStyle(LiveTokens.ink)
                .lineLimit(1)
        }
    }
}

/// 標籤的色塊：帶線的正方形，跟 app 的 PixelSwatch 同一種畫法（擴充編不進 app 的元件）。
/// 顏色是這個標籤的顏色（app 從 Tokens.Tomato 抄進卡片）；size 是線裡面的邊長。
struct LiveSwatch: View {
    let card: LiveCard
    let size: CGFloat

    var body: some View {
        LiveTokens.color(card.tint)
            .frame(width: size, height: size)
            .padding(LiveTokens.swatchEdge)
            .background { LiveTokens.line }
            .accessibilityHidden(true)
    }
}
