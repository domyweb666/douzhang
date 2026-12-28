import SwiftUI

/// 週報（倉庫的神諭卡點開）：上面一排換哪一週，下面一段一張面板。
/// 段 1 事實所有人都有；一則觀察、部落那週、往回翻、每月第一張的「上個月」是完整版。
/// 沒買的只有上週那一張，事實下面一列進付費頁；後面幾段沒有算，畫面拿不到（WeekReport.extra）。
/// 只陳述：不比上週、不寫 0、沒有的那一段整張不放。
struct WeeklyPage: View {
    var seen: RackSeen
    var desk: WeekDesk
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var tribe: TribeBook?
    @Environment(Purchases.self) private var shop
    @Environment(\.dismiss) private var dismiss
    /// 正在看哪一週；空的＝還沒翻過，就是最新那一張
    @State private var picked = ""
    @State private var isBuying = false
    @State private var editing: TagType?

    var body: some View {
        // 掛著就是看得到：在這裡改了標籤長度、名字，句子要跟著換
        let shown = seen.refreshed(from: model, book: tribe, inView: true)
        let ready = desk.refreshed(source(shown))
        let weeks = ready.book.weeks
        let key = weeks.contains(picked) ? picked : weeks.first ?? ""
        NavigationStack {
            VStack(spacing: Tokens.Week.headGap) {
                WeeklyHead(weeks: weeks, key: key, todayKey: shown.todayKey) { picked = $0 }
                if let page = ready.page(key) {
                    sheets(page, shown: shown, isLatest: key == weeks.first)
                        // 換一週就從頭看起
                        .id(key)
                } else {
                    Spacer(minLength: .zero)
                }
            }
            .background(Tokens.Pixel.parch.ignoresSafeArea())
            .navigationTitle(WordsWeek.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(Words.close) { dismiss() }
                        .tint(Tokens.Pixel.main)
                }
            }
        }
        .modifier(FullDoor(isOpen: $isBuying))
        .sheet(item: $editing) { type in
            editor(type.id)
        }
        .onAppear { turnForShot(ready) }
    }

    private func sheets(_ page: WeekReport, shown: RackSeen, isLatest: Bool) -> some View {
        ScrollView {
            VStack(spacing: Tokens.Store.panelGap) {
                WeeklyPanel {
                    WeeklyLines(lines: WordsTribe.oracleLines(page.facts))
                        .accessibilityElement(children: .combine)
                }
                if let extra = page.extra {
                    WeeklyNote(
                        note: extra.note,
                        state: shown.state,
                        onEdit: isLatest ? { editing = $0 } : nil
                    )
                    if !extra.deeds.isEmpty {
                        WeeklyDeeds(extra: extra, state: shown.state)
                    }
                    if let month = extra.month {
                        WeeklyMonth(
                            month: month,
                            state: shown.state,
                            got: shown.got?.total(Stats.rangeDays(.month, selected: month.key)),
                            isTribeOn: isTribeOn
                        )
                    }
                } else {
                    WeeklyOffer(isTribeOn: isTribeOn) { isBuying = true }
                }
            }
            .padding(.horizontal, Tokens.Layout.screenMargin)
            .padding(.bottom, Tokens.Week.bottom)
            .background(PromptTouches())
        }
        .scrollBounceBehavior(.basedOnSize)
        .defaultScrollAnchor(LaunchOptions.weekly?.isEnd == true ? .bottom : nil)
    }

    private var isTribeOn: Bool {
        tribe?.isOn == true
    }

    /// 週報要的資料。貼紙只留這一版認得的編號：不認得的叫不出名字（跟日記同一條）。
    private func source(_ shown: RackSeen) -> WeekSource {
        var side: DiaryTribe?
        if let tribe, tribe.isOn {
            let known = Set(model.achievements.all.map(\.id))
            let stickers = model.achievements.unlocked.filter { known.contains($0.key) }
            side = DiaryTribe(plots: tribe.plots, tree: tribe.tree, stickers: stickers)
        }
        return WeekSource(
            state: shown.state,
            tribe: side,
            todayKey: shown.todayKey,
            isFull: LaunchOptions.weekly?.isPaid ?? shop.allows(.weekly)
        )
    }

    /// 「改長度」：跟主畫面標籤半頁的鉛筆同一張編輯。
    @ViewBuilder
    private func editor(_ typeId: String) -> some View {
        let types = model.state.settings.types
        if let type = types.first(where: { $0.id == typeId }) {
            TagEditor(type: type, canDelete: types.count > 1) { editing = nil }
        }
    }

    /// 開發版截圖走查：翻到指定的那一張。
    private func turnForShot(_ ready: WeekDesk) {
        guard let shot = LaunchOptions.weekly else { return }
        let weeks = ready.book.weeks
        if shot.isMonth {
            picked = weeks.first { ready.page($0)?.extra?.month != nil } ?? ""
        } else if weeks.indices.contains(shot.back) {
            picked = weeks[shot.back]
        }
    }
}

/// 最上面那一排：‹ 12月21日 那週 ›。沒有紀錄的週直接跳過；只有一張就沒有箭頭。
struct WeeklyHead: View {
    /// 新的在前
    var weeks: [String]
    var key: String
    var todayKey: String
    var onPick: (String) -> Void

    var body: some View {
        let spot = weeks.firstIndex(of: key) ?? 0
        HStack(spacing: .zero) {
            if weeks.count > 1 {
                arrow(.back, label: WordsWeek.older, target: spot + 1)
            }
            Text(name)
                .font(Tokens.Store.headFont)
                .foregroundStyle(Tokens.Pixel.ink)
                .lineLimit(1)
                .minimumScaleFactor(Tokens.Cellar.goalShrink)
                .frame(maxWidth: .infinity, minHeight: Tokens.Shape.tapMin)
                .accessibilityAddTraits(.isHeader)
            if weeks.count > 1 {
                arrow(.forth, label: WordsWeek.newer, target: spot - 1)
            }
        }
        // 這一排不換行：字放到最大會比螢幕寬，到這一級為止（跟倉庫那一排一樣）
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .padding(.horizontal, Tokens.Layout.screenMargin)
    }

    private var name: String {
        key.isEmpty ? "" : WordsWeek.week(key, todayKey: todayKey)
    }

    private func arrow(_ kind: PixelRackGlyph.Kind, label: String, target: Int) -> some View {
        let isOpen = weeks.indices.contains(target)
        return Button {
            onPick(weeks[target])
        } label: {
            PixelRackGlyph(kind: kind)
                .fill(Tokens.Pixel.ink)
                .frame(width: Tokens.PixelRack.glyph, height: Tokens.PixelRack.glyph)
                .frame(width: Tokens.Shape.tapMin, height: Tokens.Shape.tapMin)
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .opacity(isOpen ? 1 : Tokens.Week.arrowOff)
        .disabled(!isOpen)
        .accessibilityLabel(label)
        // 按了讀屏停在箭頭上：值變了會自己念翻到哪一週
        .accessibilityValue(name)
    }
}
