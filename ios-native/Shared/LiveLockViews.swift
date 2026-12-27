import AppIntents
import SwiftUI

/// 鎖定畫面那張卡「夜裡的營火」（設計稿：.vibe 的 JJ-科技樹改法/gen.mjs 的 mkLockA）。
/// 左邊一欄：標籤那一行，下面是倒數與進度條，或大字；右下角村民圍著營火，最下面一條地面。
/// 底色畫在卡片自己身上、字的顏色固定（LiveTokens）：桌布、深淺色怎麼換都是同一張。
/// shown 是這一刻該畫的那一態（LiveCard.shown），到點後由系統重畫時換掉。
struct LockCard: View {
    let card: LiveCard
    let shown: LiveStage

    var body: some View {
        let counts = card.timerRange(for: shown) != nil
        let gap = counts ? LiveTokens.lockGap : LiveTokens.lockGapTight
        VStack(alignment: .leading, spacing: gap) {
            // 這一行在營火上面，可以寫到卡片右邊；下面的字要讓出營火那一塊（LockRows）
            LiveTitle(card: card, shown: shown, note: card.lockNote(for: shown))
                .padding(.trailing, LiveTokens.lockLead)
            LockRows(card: card, shown: shown)
        }
        .padding(.leading, LiveTokens.lockLead)
        .padding(.top, card.startsFrom(shown) ? LiveTokens.lockTopTight : LiveTokens.lockTop)
        .frame(
            maxWidth: .infinity,
            minHeight: LiveTokens.cardTall,
            maxHeight: LiveTokens.cardTall,
            alignment: .topLeading
        )
        .background(alignment: .bottomTrailing) { LockCamp(cheers: shown == .bell) }
        .background(LiveTokens.night)
        .dynamicTypeSize(...LiveTokens.largestType)
    }
}

/// 標籤那一行下面：倒數與會自己走的進度條；不倒數就是大字，到了多一行該做什麼、休息完多一顆開始鈕。
/// 倒數、進度條、開始鈕的寬度是固定的（最窄的手機也碰不到營火）；字會變長，右邊讓出營火那一塊，放不下就縮小。
struct LockRows: View {
    let card: LiveCard
    let shown: LiveStage

    var body: some View {
        if let range = card.timerRange(for: shown) {
            LockDigits(range: range, template: card.timerTemplate, isLong: card.timerHasHours)
            LockBar(range: range)
        } else {
            Text(card.lockHeadline(for: shown))
                .font(shown == .idle ? LiveTokens.again : LiveTokens.head)
                .foregroundStyle(shown == .bell ? LiveTokens.gold : LiveTokens.ink)
                .lineLimit(1)
                .minimumScaleFactor(LiveTokens.smallestScale)
                .padding(.trailing, LockCamp.room)
            if !card.lockTail(for: shown).isEmpty {
                Text(card.lockTail(for: shown))
                    .font(LiveTokens.tail)
                    .foregroundStyle(LiveTokens.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(LiveTokens.smallestScale)
                    .padding(.trailing, LockCamp.room)
            }
            if card.startsFrom(shown) {
                LockStartButton(card: card)
            }
        }
    }
}

/// 倒數：系統自己跳的字，換成點陣數字的字型。系統的倒數字會撐滿能用的寬度，
/// 先放一串看不見、一樣寬的字佔位置，倒數疊在上面（跟 LiveCompactTime 同一個做法）。
/// 寬度照字型算、不跟著位子縮（fixedSize）：位子不夠時系統會把最後一個數字截成「…」。
struct LockDigits: View {
    let range: ClosedRange<Date>
    let template: String
    /// 滿一小時（多「0:」兩個字）：換小一號
    let isLong: Bool

    var body: some View {
        Text(template)
            .hidden()
            .overlay(alignment: .leading) {
                Text(timerInterval: range, countsDown: true)
                    .foregroundStyle(LiveTokens.ink)
            }
            .font(isLong ? LiveTokens.digitsLong : LiveTokens.digits)
            .lineLimit(1)
            .fixedSize()
    }
}

/// 進度條：走過的是金色，系統自己走（只有系統的直條會自己走，自己畫的不會動）。
/// 系統的條 4 點高、兩頭圓：拉高、兩頭多出去的切掉，外面加一圈線，才是方的。讀屏念倒數就夠，這條略過。
struct LockBar: View {
    let range: ClosedRange<Date>

    var body: some View {
        ProgressView(
            timerInterval: range,
            countsDown: false,
            label: { EmptyView() },
            currentValueLabel: { EmptyView() }
        )
        .progressViewStyle(LinearProgressViewStyle())
        .tint(LiveTokens.gold)
        .scaleEffect(x: 1, y: LiveTokens.barStretch)
        .padding(.horizontal, -LiveTokens.barOver)
        .frame(width: LiveTokens.barWide, height: LiveTokens.barTall)
        .background(LiveTokens.track)
        .clipped()
        .padding(LiveTokens.swatchEdge)
        .background(LiveTokens.line)
        .accessibilityHidden(true)
    }
}

/// 開始鈕：同一個標籤開始下一趟，在 app 的行程裡跑（StartNextIntent）。金色的像素鈕：
/// 外框四邊各一條、四個角空著，下緣厚一點，上緣一條亮邊（跟 app 的主按鈕同一種畫法）。
struct LockStartButton: View {
    let card: LiveCard

    var body: some View {
        let edge = LiveTokens.startEdge
        Button(intent: StartNextIntent(typeId: card.typeId)) {
            Text(card.words.start)
                .font(LiveTokens.button)
                .tracking(LiveTokens.buttonTracking)
                .foregroundStyle(LiveTokens.onGold)
                .lineLimit(1)
                .minimumScaleFactor(LiveTokens.smallestScale)
                .frame(width: LiveTokens.startWide, height: LiveTokens.startTall)
                .background(alignment: .top) { LiveTokens.goldLit.frame(height: edge) }
                .background(LiveTokens.gold)
                .background { LiveTokens.line.padding(.horizontal, -edge) }
                .background {
                    LiveTokens.line
                        .padding(.top, -edge)
                        .padding(.bottom, -(edge + LiveTokens.startDepth))
                }
                .padding(edge)
                .padding(.bottom, LiveTokens.startDepth)
        }
        .buttonStyle(.plain)
    }
}

/// 右下角：兩個村民圍著營火，最下面一條地面。
/// cheers（到了）：村民舉手、營火換另一拍、火上面飄三點火星。
/// 圖是靜的，只有換狀態那一刻會換。純裝飾，讀屏略過。
struct LockCamp: View {
    var cheers: Bool

    /// 村民、營火、村民排起來多寬
    static let wide = CGFloat(WidgetGridMath.width(LiveCampGrid.villager)) * LiveTokens.folkCell
        + CGFloat(WidgetGridMath.width(LiveCampGrid.fire)) * LiveTokens.fireCell
        + CGFloat(WidgetGridMath.width(LiveCampGrid.farmer)) * LiveTokens.folkCell
        + LiveTokens.campGap * 2
    /// 左邊那一欄（標籤那一行以外）右邊要讓出多少
    static let room = wide + LiveTokens.campTrail + LiveTokens.campRoom

    var body: some View {
        let grid = LiveCampGrid.self
        let folk = LiveTokens.folkCell
        ZStack(alignment: .bottomTrailing) {
            LiveTokens.ground
                .frame(height: LiveTokens.groundTall)
                .overlay(alignment: .top) { LiveTokens.track.frame(height: LiveTokens.groundEdge) }
            HStack(alignment: .bottom, spacing: LiveTokens.campGap) {
                LiveSprite(rows: cheers ? grid.villagerRaise : grid.villager, cell: folk)
                LiveSprite(rows: cheers ? grid.fireAlt : grid.fire, cell: LiveTokens.fireCell)
                    .overlay(alignment: .topLeading) {
                        if cheers {
                            sparks
                        }
                    }
                LiveSprite(rows: cheers ? grid.farmerRaise : grid.farmer, cell: folk)
            }
            .padding(.trailing, LiveTokens.campTrail)
            .padding(.bottom, LiveTokens.campFoot)
        }
        .accessibilityHidden(true)
    }

    private var sparks: some View {
        ZStack(alignment: .topLeading) {
            ForEach(LiveTokens.sparks.indices, id: \.self) { index in
                LiveTokens.gold
                    .frame(width: LiveTokens.sparkSide, height: LiveTokens.sparkSide)
                    .offset(LiveTokens.sparks[index])
            }
        }
    }
}

/// 一張格子圖（LiveCampGrid）：同一個字的格子合成一個形狀一次塗完（WidgetCells），照 LiveTokens.campInks 上色。
struct LiveSprite: View {
    var rows: [String]
    var cell: CGFloat

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let side = WidgetGridMath.snapped(cell, scale: displayScale)
        ZStack {
            ForEach(WidgetGridMath.keys(rows), id: \.self) { key in
                WidgetCells(rows: rows, keys: [key])
                    .fill(
                        LiveTokens.campInks[key].map(LiveTokens.color) ?? .clear,
                        style: FillStyle(antialiased: false)
                    )
            }
        }
        .frame(
            width: CGFloat(WidgetGridMath.width(rows)) * side,
            height: CGFloat(rows.count) * side
        )
    }
}
