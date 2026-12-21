import SwiftUI

/// 部落的日記：主畫面右上角的時代鈕打開的半頁（HomeTribe 包一層 NavigationStack），自己帶標題與關閉鈕。
/// 一共專注多久、精怪與建議卡、神諭、發生過的事。
struct TribeDiary: View {
    var snapshot: TribeSnapshot
    var book: TribeBook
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
                TribeHistory(events: snapshot.history)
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

/// 建議卡的全文：半頁，標題是那個儀式的名字。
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
