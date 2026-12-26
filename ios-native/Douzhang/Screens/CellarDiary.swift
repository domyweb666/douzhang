import SwiftUI
import UIKit

/// 日記開著的半頁：那一天的收據（可以改字），或那一天的時間格。
enum DiaryOpen: Identifiable {
    case receipt(String)
    case hours(String)

    var id: String {
        switch self {
        case let .receipt(key): "receipt-\(key)"
        case let .hours(key): "hours-\(key)"
        }
    }
}

/// 繩子要不要重排看這幾樣：紀錄、地塊、樹、貼紙有變才重算，畫面自己重畫不算。
private struct DiarySource: Equatable {
    var state: AppState
    var tribe: DiaryTribe?
}

/// 地窖的「日記」（GG4）：原本的紀錄與部落日記的「發生過的事」合成一條繩。
/// 最上面一張是時代、一共專注多久與貼紙；再來是這一週七格；下面一天一段，新的那天在上。
/// 「整個月」換成一個月的格子（CellarMonth），點一天回到這裡的那一天。
/// 點一趟開那天的收據；點每天的標頭開那天的時間格（多米 12-25：時間格只留「天」）。
/// 一天一段懶載入；捲到某一天只用一次性的 scrollTo：
/// 綁捲動位置在高度不一的列上卡死過。
struct CellarDiary: View {
    var seen: RackSeen
    /// 正在看哪個月；nil 是平常那條繩
    @Binding var month: String?
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    /// 排好的繩：進來排一次，來源變了才再排
    @State private var days: [DiaryDay] = []
    @State private var opened: DiaryOpen?
    /// 繩一出現就捲到這一天（在整個月點的那天）；捲過就清掉。截圖走查可以指定
    @State private var landing = LaunchOptions.rackPicked

    /// 部落算好的那一份；部落關掉是 nil
    private var shot: TribeSnapshot? {
        guard let book, book.isOn else { return nil }
        return desk?.snapshot
    }

    var body: some View {
        // 掛著就是看得到，所以每次都照 model 現在的樣子（RackSeen 自己會擋掉沒變的）
        let shown = seen.refreshed(from: model, book: book, inView: true)
        Group {
            if let month {
                CellarMonth(
                    shown: shown,
                    days: days,
                    month: month,
                    isTribeOn: shot != nil,
                    onMonth: { self.month = $0 },
                    onBack: { leaveMonth(to: "") },
                    onPick: { leaveMonth(to: $0) }
                )
            } else {
                strand(shown)
            }
        }
        .onChange(of: source(shown.state), initial: true) { _, next in
            days = DiaryRope.days(next.state, tribe: next.tribe)
        }
        .sheet(item: $opened) { item in
            switch item {
            case let .receipt(key):
                DaySheet(dayKey: key, day: model.state.days[key])
            case let .hours(key):
                DiaryHours(dayKey: key, seen: seen)
            }
        }
    }

    /// 平常的樣子：最上面那張、這一週、一天一段的繩。
    private func strand(_ shown: RackSeen) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Tokens.Diary.panelGap) {
                    CellarDiaryTop(shot: shot)
                        .modifier(StrataLate(row: 1))
                        .modifier(StrataRoomFade())
                    if Receipt.hasAnyRecord(shown.state) {
                        CellarDiaryWeek(
                            state: shown.state,
                            todayKey: shown.todayKey,
                            onMonth: { month = DayKeys.shiftMonth(shown.todayKey, months: 0) },
                            onPick: { jump(to: $0, proxy: proxy) }
                        )
                        .modifier(StrataLate(row: 2))
                    } else {
                        CellarDiaryEmpty(wiped: shown.wiped)
                            .modifier(StrataLate(row: 2))
                    }
                    rope(shown)
                }
                .padding(.horizontal, Tokens.Cellar.side)
                .background(PromptTouches())
            }
            .contentMargins(.bottom, Tokens.Layout.bottomClear, for: .scrollContent)
            .scrollIndicators(.hidden)
            .task { await land(proxy) }
        }
    }

    private func rope(_ shown: RackSeen) -> some View {
        let latest = DiaryWeek.latest(days)
        return ForEach(days) { day in
            CellarDiaryDay(
                day: day,
                state: shown.state,
                todayKey: shown.todayKey,
                got: shot == nil ? nil : shown.got,
                status: latest?.dayKey == day.key ? status(latest, state: shown.state) : nil,
                onOpen: { opened = $0 }
            )
            // 每一天都一起停：上面那兩張晚停，這裡不能比它們早，不然會疊到
            .modifier(StrataLate(row: 3))
            .id(day.key)
        }
    }

    /// 繩要的資料。貼紙只留這一版認得的編號：不認得的叫不出名字。
    private func source(_ state: AppState) -> DiarySource {
        guard let book, book.isOn else { return DiarySource(state: state) }
        let known = Set(model.achievements.all.map(\.id))
        let stickers = model.achievements.unlocked.filter { known.contains($0.key) }
        return DiarySource(
            state: state,
            tribe: DiaryTribe(plots: book.plots, tree: book.tree, stickers: stickers)
        )
    }

    /// 最新那一趟下面的現況：那個標籤的物資現在幾份、離下一樣還差幾份。
    /// 部落關掉、五棟都蓋好、新手村民還在帶路時沒有（跟首頁那一顆同一個規矩）。
    private func status(_ latest: DiaryLatest?, state: AppState) -> DiaryStatus? {
        guard let latest, let shot, shot.step == nil else { return nil }
        let type = Tribe.owner(state, latest.bean)
        guard let goal = TribeGoal.find(shot, typeId: type.id) else { return nil }
        let text = WordsDiary.status(
            goods: TribeRule.goods(goal.god),
            balance: shot.stocks.first { $0.id == type.id }?.balance ?? 0,
            name: WordsTribe.buildingName(goal.god, tier: goal.tier),
            lack: goal.lack
        )
        return DiaryStatus(index: latest.index, goal: goal, color: type.color, text: text)
    }

    /// 從整個月回來。key 是點的那一天；空的就停在最上面。
    private func leaveMonth(to key: String) {
        landing = key
        month = nil
        UIAccessibility.post(notification: .screenChanged, argument: nil)
    }

    /// 繩剛出現：直接捲到指定的那一天。中間隔著的那幾天還沒排過、高度是估的，
    /// 排好之後同一個地方再捲兩次（跟原本月曆的 settle 同一個做法），之後就不再碰捲動位置。
    private func land(_ proxy: ScrollViewProxy) async {
        let key = landing
        guard !key.isEmpty else { return }
        landing = ""
        proxy.scrollTo(key, anchor: .top)
        for wait in [Params.rackSettleMs, Params.rackSettleGapMs] {
            try? await Task.sleep(for: .milliseconds(wait))
            guard !Task.isCancelled else { return }
            proxy.scrollTo(key, anchor: .top)
        }
    }

    /// 那天沒有事就不動。
    private func jump(to key: String, proxy: ScrollViewProxy) {
        guard days.contains(where: { $0.key == key }) else { return }
        withAnimation(Tokens.Motion.transition) {
            proxy.scrollTo(key, anchor: .top)
        }
    }
}

/// 還沒有任何紀錄：字與動作跟原本的紀錄頁一樣（第一次是回地面開始，剛清空是去行囊匯入）。
struct CellarDiaryEmpty: View {
    var wiped: Bool
    @Environment(AppModel.self) private var model

    var body: some View {
        PixelPanel {
            VStack(spacing: Tokens.Layout.group) {
                Text(wiped ? Words.wipedLine : Words.rackEmpty)
                    .font(Tokens.Fonts.title3)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                CompactButton(label: wiped ? Words.wipedAction : Words.rackEmptyAction) {
                    model.page = wiped ? .pack : .home
                }
            }
            .padding(.vertical, Tokens.Layout.section)
        }
    }
}

/// 一天的時間格（原本紀錄頁的「天」），從那天的標頭打開的半頁。點方塊開那天的收據。
struct DiaryHours: View {
    var dayKey: String
    var seen: RackSeen
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(\.dismiss) private var dismiss
    @State private var openDay: OpenDay?

    var body: some View {
        // 在這裡開收據改了字，格子上的字要跟著變
        let shown = seen.refreshed(from: model, book: book, inView: true)
        NavigationStack {
            RackTimeGrid(
                state: shown.state,
                view: .day,
                keys: [dayKey],
                todayKey: shown.todayKey,
                got: shown.got,
                onPickDay: { _ in },
                onOpen: { openDay = OpenDay(id: $0) }
            )
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .padding(.horizontal, Tokens.Layout.screenMargin)
            .background(Tokens.Pixel.parch.ignoresSafeArea())
            .navigationTitle(Words.monthDay(dayKey))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(Words.close) { dismiss() }
                        .tint(Tokens.Pixel.main)
                }
            }
        }
        .sheet(item: $openDay) { day in
            DaySheet(dayKey: day.id, day: model.state.days[day.id])
        }
    }
}
