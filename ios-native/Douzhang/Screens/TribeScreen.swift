import SwiftUI

/// 村子（遊戲層「神之意志」）：一幅場景、一張「正在蓋」、底下一顆鈕，左上進日記、右上關閉。
/// 從待機與休息畫面右上角那顆小圓鈕（TribeDoor）或休息畫面那張卡（TribeRiseCard）打開。
/// 內容全部從收下的番茄算（Tribe.snapshot），會掃整份紀錄：只在打開、紀錄變了、蓋了一棟時算一次，
/// 存在 snapshot 裡，不在每次重畫時算。
struct TribeScreen: View {
    var book: TribeBook
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var snapshot: TribeSnapshot?
    /// 開著看詳細的那一棟
    @State private var detail: TribeLine?
    /// 推進日記了。截圖走查可以一打開就在日記
    @State private var diary = LaunchOptions.tribeDiary
    /// 蓋了幾棟：數字變了就輕震一下
    @State private var raised = 0

    var body: some View {
        NavigationStack {
            ZStack {
                Tokens.Colors.background.ignoresSafeArea()
                if let snapshot {
                    village(snapshot)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(WordsTribeUI.diary) { diary = true }
                        .tint(Tokens.Colors.accentText)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(Words.close) { dismiss() }
                        .tint(Tokens.Colors.accentText)
                }
            }
        }
        .onChange(of: model.state, initial: true) { _, _ in refresh() }
        .sheet(item: $detail) { line in
            TribeSiteSheet(line: line)
        }
        .haptic(.impact(weight: .light), trigger: raised)
    }

    /// 現在用的標籤：休息中是剛收下那顆的，待機是首頁選著的那個
    private var typeId: String {
        if model.phase == .rest, let run = model.state.restRun {
            return run.typeId
        }
        return model.state.settings.typeId
    }

    private func village(_ snap: TribeSnapshot) -> some View {
        let site = snap.hasFire ? snap.site(typeId: typeId) : nil
        return VStack(spacing: Tokens.Layout.group) {
            ScrollView {
                VStack(alignment: .leading, spacing: Tokens.Layout.group) {
                    scene(snap, site: site)
                    if let site {
                        TribeSiteCard(line: site) { detail = site }
                    } else {
                        TribeNote(text: WordsTribeUI.noFire)
                    }
                }
                .padding(.top, Tokens.Space.s)
                .background(PromptTouches())
            }
            .scrollBounceBehavior(.basedOnSize)
            mainButton(site)
        }
        .padding(.horizontal, Tokens.Layout.screenMargin)
        .padding(.bottom, Tokens.Layout.group)
        .navigationTitle(WordsTribe.eraName(snap.era))
        .navigationDestination(isPresented: $diary) {
            TribeDiary(snapshot: snap, book: book)
        }
    }

    /// 蓋滿了是「○○蓋好了」，其他時候都是開始下一顆。
    @ViewBuilder
    private func mainButton(_ site: TribeLine?) -> some View {
        if let site, site.next == .canBuild {
            BigButton(label: WordsTribeUI.finish(site)) { build(site) }
        } else {
            BigButton(label: site == nil ? WordsTribeUI.startFirst : WordsTribeUI.startNext) {
                start()
            }
        }
    }

    /// 最上面那幅：蓋好的每一棟照線的順序排，正在蓋的那一棟接在自己那條線後面；
    /// 還在出沒的精怪與學會的儀式分開給。
    private func scene(_ snap: TribeSnapshot, site: TribeLine?) -> some View {
        let buildings = snap.lines.flatMap { line -> [PixelBuilding] in
            var list = (0 ..< line.built).map { index in
                PixelBuilding(god: line.god, tier: index + 1, color: line.color)
            }
            if line.id == site?.id, line.next != .done {
                list.append(PixelBuilding(
                    god: line.god,
                    tier: line.tier,
                    color: line.color,
                    share: line.share
                ))
            }
            return list
        }
        let wandering = snap.spirits.filter { !$0.learned && $0.count >= 1 }.map(\.kind)
        let learned = snap.spirits.filter(\.learned).map(\.kind)
        return PixelScene(
            era: snap.era,
            buildings: buildings,
            spirits: wandering,
            learned: learned,
            hasFire: snap.hasFire
        )
        .clipShape(RoundedRectangle(cornerRadius: Tokens.Shape.radiusCard))
    }

    private func refresh() {
        let next = Tribe.snapshot(
            model.state,
            built: book.built,
            builtAt: book.builtAt,
            now: TimeText.nowMillis()
        )
        if next != snapshot {
            snapshot = next
        }
    }

    /// 蓋滿的這一棟算蓋好：帶著動畫換成下一棟（減少動態開著就直接換），震一下。
    private func build(_ line: TribeLine) {
        guard line.next == .canBuild else { return }
        Feel.change {
            book.build(line, now: TimeText.nowMillis())
            refresh()
        }
        raised += 1
    }

    /// 開始一顆同標籤的。休息中就先結束休息；計時一開始這一頁會自己收掉（TribeDoor）。
    private func start() {
        let chosen = typeId
        if model.phase == .rest {
            model.backFromRest()
        }
        model.start(typeId: chosen)
    }
}
