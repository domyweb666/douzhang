import SwiftUI

/// 週報的一張面板：跟倉庫同一種框，沒有標題。
struct WeeklyPanel<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Tokens.Store.pad)
            .pixelFrame(fill: Tokens.Pixel.parchHi)
    }
}

/// 一句一行的事實。倉庫的神諭卡與週報的段 1 共用。
struct WeeklyLines: View {
    var lines: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Store.lineGap) {
            ForEach(lines, id: \.self) { line in
                Text(line)
                    .font(Tokens.Store.bodyFont)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// 段 2：一則觀察，或「再多做幾趟，這裡會多一句」。斷了回來那週、這四週都講過了，整張不放。
struct WeeklyNote: View {
    var note: WeekNote
    var state: AppState
    /// 長度那一則下面的「改長度」。往回翻的那幾張是 nil：那是以前的長度
    var onEdit: ((TagType) -> Void)?

    var body: some View {
        switch note {
        case .quiet:
            EmptyView()
        case .notEnough:
            WeeklyPanel {
                Text(WordsWeek.notEnough)
                    .font(Tokens.Store.bodyFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                    .fixedSize(horizontal: false, vertical: true)
            }
        case let .found(finding):
            WeeklyPanel {
                VStack(alignment: .leading, spacing: Tokens.Week.editTop) {
                    WeeklyLines(lines: [text(finding)])
                    if let onEdit, let type = editable(finding) {
                        Button(WordsWeek.editLength) { onEdit(type) }
                            .buttonStyle(PixelTextStyle())
                    }
                }
            }
        }
    }

    private func text(_ finding: WeekFinding) -> String {
        WordsWeek.finding(finding) { Machine.typeOf(state, $0).name }
    }

    /// 現在還在的標籤才改得了。
    private func editable(_ finding: WeekFinding) -> TagType? {
        guard case let .length(line) = finding else { return nil }
        return state.settings.types.first { $0.id == line.typeId }
    }
}

/// 段 3：那週蓋好的、學會的、拿到的貼紙，最多三條，多的寫「還有 N 樣」。
struct WeeklyDeeds: View {
    var extra: WeekExtra
    var state: AppState
    @Environment(AppModel.self) private var model

    var body: some View {
        StoreCard(title: WordsWeek.deedsTitle) {
            VStack(alignment: .leading, spacing: Tokens.Week.deedGap) {
                ForEach(Array(extra.deeds.enumerated()), id: \.offset) { item in
                    row(item.element)
                }
                if extra.moreDeeds > 0 {
                    Text(WordsWeek.moreDeeds(extra.moreDeeds))
                        .font(Tokens.Store.smallFont)
                        .foregroundStyle(Tokens.Pixel.inkSub)
                }
            }
            .padding(.top, Tokens.Store.titleGap)
        }
    }

    private func row(_ deed: WeekDeed) -> some View {
        HStack(spacing: Tokens.Store.rowGap) {
            if case let .built(raise) = deed {
                DiaryHouse(
                    god: raise.god,
                    tier: raise.tier,
                    color: Machine.typeOf(state, raise.typeId).color
                )
            }
            WeeklyLines(lines: [text(deed)])
        }
        .accessibilityElement(children: .combine)
    }

    private func text(_ deed: WeekDeed) -> String {
        switch deed {
        case let .built(raise):
            WordsTribe.history(.built(raise))
        case let .learned(key):
            WordsDiary.learned(key)
        case let .sticker(name):
            WordsDiary.sticker(model.achievements.all.filter { $0.id == name }.map(\.title))
        }
    }
}

/// 每個月第一張的「上個月」：事實那一段與色塊月曆，跟日記「整個月」同一份元件，只看不點。
struct WeeklyMonth: View {
    var month: WeekMonth
    var state: AppState
    var got: Int?
    var isTribeOn: Bool

    var body: some View {
        VStack(spacing: Tokens.Store.panelGap) {
            DiaryMonthFacts(
                title: WordsWeek.lastMonth(month.key),
                sum: month.sum,
                got: isTribeOn ? got : nil,
                state: state,
                isTribeOn: isTribeOn
            )
            DiaryMonthGrid(weeks: month.grid, state: state) { _ in }
        }
    }
}

/// 沒買的人在事實下面看到的一列：說還有什麼，點了進付費頁。不放鎖頭、不放假數字。
struct WeeklyOffer: View {
    var isTribeOn: Bool
    var onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            WeeklyPanel {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Tokens.Store.rowGap) {
                        about.lineLimit(1)
                        Spacer(minLength: .zero)
                        full
                    }
                    VStack(alignment: .leading, spacing: Tokens.Store.lineGap) {
                        about.fixedSize(horizontal: false, vertical: true)
                        full
                    }
                }
                .frame(minHeight: Tokens.Week.offerTall - Tokens.Store.pad)
                .multilineTextAlignment(.leading)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityElement(children: .combine)
    }

    private var about: some View {
        Text(WordsWeek.offer(isTribeOn: isTribeOn))
            .font(Tokens.Store.bodyFont)
            .foregroundStyle(Tokens.Pixel.ink)
    }

    private var full: some View {
        HStack(spacing: Tokens.Week.offerGap) {
            Text(WordsWeek.full)
                .font(Tokens.Store.smallFont)
            PixelGlyphView(kind: .forward, size: Tokens.PixelHome.glyphSmall)
        }
        .foregroundStyle(Tokens.Pixel.inkSub)
        .fixedSize()
    }
}

/// 從設定頁以外的地方開付費頁。開關前後怎麼處理上一次的結果，跟設定頁那一列同一套（SettingsPurchase）。
struct FullDoor: ViewModifier {
    @Binding var isOpen: Bool
    @Environment(Purchases.self) private var shop

    func body(content: Content) -> some View {
        @Bindable var shop = shop
        content
            .onChange(of: isOpen) { _, opens in
                if opens {
                    shop.lastNote = shop.lastNote?.kept(shop.status)
                }
            }
            .fullScreenCover(isPresented: $isOpen, onDismiss: forget) {
                FullScreen(note: $shop.lastNote) { isOpen = false }
            }
    }

    /// 在付費頁講過的不再講一次，錢還沒定論的例外；買到一半關掉的留著等結果。
    private func forget() {
        if !shop.isBusy {
            shop.lastNote = shop.lastNote?.kept(shop.status)
        }
    }
}
