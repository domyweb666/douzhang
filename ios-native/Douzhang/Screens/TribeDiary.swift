import SwiftUI

/// 部落的日記：整頁部落右上的「日記」打開的半頁（TribeScreen 包一層 NavigationStack），自己帶標題與關閉鈕。
/// 一共專注多久、精怪與建議卡、神諭、村民記下的、發生過的事（含帶回來的、湊出來的東西）。
struct TribeDiary: View {
    var snapshot: TribeSnapshot
    var book: TribeBook
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(\.dismiss) private var dismiss
    /// 開著哪一張建議卡
    @State private var advice: TribeSpirit?
    /// 這次打開時，神諭是還沒看過的那一週
    @State private var oracleIsNew = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Tokens.Layout.section) {
                if snapshot.hasFire {
                    TribeTotalCard(snapshot: snapshot)
                }
                TribeSpiritCards(
                    spirits: snapshot.spirits,
                    isNew: { !book.hasSeenCard($0) },
                    onOpen: openAdvice
                )
                if let oracle = snapshot.oracle {
                    TribeOracleCard(oracle: oracle, isNew: oracleIsNew)
                }
                if let tales = desk?.trips?.tales, !tales.isEmpty {
                    TripTales(tales: tales)
                }
                history
            }
            .padding(.horizontal, Tokens.Layout.screenMargin)
            .padding(.top, Tokens.Space.s)
            .padding(.bottom, Tokens.Space.section)
            .background(PromptTouches())
        }
        .background(Tokens.Colors.background.ignoresSafeArea())
        .navigationTitle(WordsTribeUI.diary)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(Words.close) { dismiss() }
                    .tint(Tokens.Colors.accentText)
            }
        }
        .onAppear(perform: noteOracle)
        .sheet(item: $advice) { spirit in
            TribeAdvice(kind: spirit.kind)
        }
    }

    private var history: some View {
        TribeHistory(
            events: snapshot.history,
            found: desk?.trips?.found ?? [:],
            made: desk?.trips?.made ?? [:],
            deeds: desk?.trips?.deeds ?? []
        )
    }

    /// 記下神諭是不是新的，然後當作看過。
    private func noteOracle() {
        guard let oracle = snapshot.oracle, book.isOracleNew(oracle) else { return }
        oracleIsNew = true
        book.markOracleSeen(oracle.weekKey)
    }

    private func openAdvice(_ spirit: TribeSpirit) {
        advice = spirit
        book.markCardSeen(spirit.kind)
    }
}

/// 說明開著的那一隻精怪。sheet(item:) 要一個有 id 的東西（TribePick 的做法）。
struct TribeMet: Identifiable {
    var id: TribeSpiritKind
}

/// 在場景上點到還在出沒的精怪開的說明半頁：跟日記裡點卡片開的是同一張（TribeAdvice），
/// 開了也照同一條路記成看過。開著哪一隻只有一份（TribeDesk.met）；
/// 整頁部落蓋在上面時，底下那一個 presents 是 false，不會兩邊各開各的。
/// 掛在自己沒有別的半頁的 View 上（地塊的半頁在 TribeYard、日記在整頁部落的日記鈕）。
struct TribeMeetSheet: ViewModifier {
    var desk: TribeDesk
    var presents = true
    @Environment(TribeBook.self) private var book: TribeBook?

    func body(content: Content) -> some View {
        content
            .sheet(item: met) { item in
                TribeAdvice(kind: item.id)
            }
            .onChange(of: desk.met) { _, kind in
                if let kind, presents {
                    book?.markCardSeen(kind)
                }
            }
    }

    private var met: Binding<TribeMet?> {
        Binding(
            get: { presents ? desk.met.map { TribeMet(id: $0) } : nil },
            set: { next in
                if next == nil, presents {
                    desk.met = nil
                }
            }
        )
    }
}

/// 建議卡的全文：半頁，標題是那個儀式的名字。日記裡點卡片、場景上點精怪開的都是這一張。
struct TribeAdvice: View {
    var kind: TribeSpiritKind

    var body: some View {
        SheetCard(title: WordsTribe.cardTitle(kind)) {
            Text(WordsTribe.cardBody(kind))
                .font(Tokens.Fonts.body)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// 日記裡「村民記下的」：回答某幾題多出來的一段，新的在上。
struct TripTales: View {
    var tales: [TripTale]

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            Text(WordsTrip.talesTitle)
                .font(Tokens.Fonts.title3)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .accessibilityAddTraits(.isHeader)
            ForEach(tales.reversed(), id: \.ask) { tale in
                VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                    Text(WordsTribeUI.historyDay(tale.time))
                        .font(Tokens.Fonts.caption)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                    Text(WordsTrip.tale(tale.ask))
                        .font(Tokens.Fonts.body)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .modifier(TribeCardLook())
                .accessibilityElement(children: .combine)
            }
        }
    }
}
