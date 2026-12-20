import SwiftUI

/// 部落（遊戲層「神之意志」）：一整頁往下捲，右上關閉。從待機與休息畫面右上角那顆小圓鈕打開（TribeDoor）。
/// 由上到下：像素場景 → 現在的時代 → 每個標籤一條線（三棟、可以蓋的有一顆鈕）→ 精怪 → 神諭 → 部落史。
/// 內容全部從收下的番茄算（Tribe.snapshot），會掃整份紀錄：只在打開、紀錄變了、蓋了一棟時算一次，
/// 存在 snapshot 裡，不在每次重畫時算。
struct TribeScreen: View {
    var book: TribeBook
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var snapshot: TribeSnapshot?
    /// 開著哪一張建議卡
    @State private var advice: TribeSpirit?
    /// 這次打開時，神諭是還沒看過的那一週
    @State private var oracleIsNew = false
    /// 蓋了幾棟：數字變了就輕震一下
    @State private var raised = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                if let snapshot {
                    page(snapshot)
                }
            }
            // 只給截圖走查捲到精怪與神諭用，正式 build 一律從最上面開始
            .defaultScrollAnchor(LaunchOptions.tribeEnd ? UnitPoint(x: 0.5, y: 0.55) : nil)
            .background(Tokens.Colors.background.ignoresSafeArea())
            .navigationTitle(WordsTribeUI.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(Words.close) { dismiss() }
                        .tint(Tokens.Colors.accentText)
                }
            }
        }
        .onChange(of: model.state, initial: true) { _, _ in refresh() }
        .sheet(item: $advice) { spirit in
            TribeAdvice(kind: spirit.kind)
        }
        .haptic(.impact(weight: .light), trigger: raised)
    }

    private func page(_ snap: TribeSnapshot) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.section) {
            scene(snap)
            TribeEraCard(snapshot: snap)
            TribeLines(lines: snap.lines, onBuild: build)
            TribeSpiritCards(
                spirits: snap.spirits,
                isNew: { !book.hasSeenCard($0) },
                onOpen: openAdvice
            )
            if let oracle = snap.oracle {
                TribeOracleCard(oracle: oracle, isNew: oracleIsNew)
            }
            TribeHistory(events: snap.history)
        }
        .padding(.horizontal, Tokens.Layout.screenMargin)
        .padding(.top, Tokens.Space.s)
        .padding(.bottom, Tokens.Space.section)
        .background(PromptTouches())
    }

    /// 最上面那幅：蓋好的每一棟照線的順序排，還在出沒的精怪與學會的儀式分開給。
    private func scene(_ snap: TribeSnapshot) -> some View {
        let buildings = snap.lines.flatMap { line in
            (0 ..< line.built).map { index in
                PixelBuilding(god: line.god, tier: index + 1, color: line.color)
            }
        }
        let wandering = snap.spirits.filter { !$0.learned && $0.count >= 1 }.map(\.kind)
        let learned = snap.spirits.filter(\.learned).map(\.kind)
        return PixelScene(
            era: snap.era,
            buildings: buildings,
            spirits: wandering,
            learned: learned
        )
        .clipShape(RoundedRectangle(cornerRadius: Tokens.Shape.radiusCard))
    }

    /// 重新算一次。第一次算好時順便記下神諭是不是新的，然後當作看過。
    private func refresh() {
        let next = Tribe.snapshot(
            model.state,
            built: book.built,
            builtAt: book.builtAt,
            now: TimeText.nowMillis()
        )
        if snapshot == nil, let oracle = next.oracle {
            oracleIsNew = book.isOracleNew(oracle)
            book.markOracleSeen(oracle.weekKey)
        }
        if next != snapshot {
            snapshot = next
        }
    }

    /// 蓋下一棟：帶著動畫換（減少動態開著就直接換），震一下。不能蓋的線按了不動。
    private func build(_ line: TribeLine) {
        guard line.next == .canBuild else { return }
        Feel.change {
            book.build(line, now: TimeText.nowMillis())
            refresh()
        }
        raised += 1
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
