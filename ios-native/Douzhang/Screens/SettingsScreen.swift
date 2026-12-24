import SwiftUI
import VeggieKit

/// 設定頁現在開著哪張半頁。
enum SettingsSheet: Identifiable, Hashable {
    case tag(String), restShort, restLong

    var id: Self {
        self
    }
}

/// 設定（左右滑三頁的右邊那頁）。順序照多米 iOS 開發準則 3-3：
/// 成就卡（照豆鍵排最上面）→ 主題卡 → app 專屬（標籤、節奏、專注、手感）→ 一般 → 資料（清除排最後）→ 購買 → 支援 → 關於 → 頁尾。
/// 列的樣子與全家共用的字來自 VeggieKit，顏色與字級在最外層用 veggieStyle 給一次。
/// 改完立刻生效（下一拍就讀新設定）。卡片下不放常駐說明，只有出錯與結果才出現一行（3-4）。
/// 番茄工作法只留一列，點了用 NavigationStack 推進一頁（SettingsRhythmPage）。推進去的時候左右滑換頁鎖住
/// （PagerMotion.pushed），左緣滑回只剩返回一個意思。設定這一層的導覽列藏起來，標題照舊用 PageTitle。
struct SettingsScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var shop
    @Environment(PagerMotion.self) private var pager
    @Environment(TribeBook.self) private var tribe: TribeBook?
    @State private var sheet: SettingsSheet?

    var body: some View {
        @Bindable var pager = pager
        NavigationStack {
            list
                // 推進去那頁的返回鍵寫「設定」；這一層導覽列藏著，看不到這個標題
                .navigationTitle(Words.settings)
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(isPresented: $pager.pushed) {
                    SettingsRhythmPage { sheet = $0 }
                }
                // 支援那一區的「支援對話」列推進來的「我的回報」清單
                .navigationDestination(isPresented: $pager.supportOpen) {
                    if let chat = SupportChatSetup.config {
                        SupportChatPage(config: chat)
                    }
                }
        }
        // 支援對話的輸入列在最下面：鍵盤出來時整疊抬到鍵盤上緣
        .modifier(KeyboardRoom(active: pager.supportOpen))
        // 半頁掛在整個 NavigationStack 外面：推進去那頁開短休息、長休息也從這裡開
        .sheet(item: $sheet) { which in sheetBody(which) }
        .veggieStyle(.pixel)
        // 外面三頁的 scrollDisabled 會一路傳進來：推進去鎖住左右滑時，這裡面的上下捲動與半頁照樣能捲
        .environment(\.isScrollEnabled, true)
        .task { await openRhythmForShot() }
    }

    private var list: some View {
        VStack(spacing: .zero) {
            PageTitle(text: Words.settings)
            // ScrollViewReader 只給開發版截圖走查捲到「資料」那區用，正式 build 不捲
            ScrollViewReader { proxy in
                scroller.task { await scrollToDataForShot(proxy) }
            }
        }
        // NavigationStack 自己會鋪系統底色，這裡鋪回中階的羊皮紙（跟著主題）
        .background(Tokens.Pixel.parch.ignoresSafeArea())
    }

    private var scroller: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Tokens.Layout.section) {
                // 成就卡排最上面（照豆鍵設定頁的入口）
                SettingsAchievements()
                // 主題卡：七個圓片點一下就換（12-13 晚上設計稿 M，從「一般」那一列搬上來）
                SettingsThemeCard()
                types
                rhythmRow
                // 完整版才有的列，沒買不列（準則 3-4）
                if shop.allows(.shield) {
                    SettingsShield()
                }
                feel
                developer
                // 更新提示的測試鈕：只有開發版與 TestFlight 版看得到
                SettingsUpdateTests()
                // 像素樣本頁（介面改版 DD1）：一樣只有開發版與 TestFlight 版看得到
                PixelSampleEntry()
                SettingsGeneral()
                SettingsData().id(Self.dataAnchor)
                SettingsPurchase()
                SettingsSupport()
                SettingsAbout()
            }
            .padding(.top, Tokens.Layout.section)
            .padding(.bottom, Tokens.Layout.bottomClear)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }

    private static let dataAnchor = "settings-data"

    /// 開發版截圖走查：換到設定頁之後，把「資料」那區捲到最上面。
    private func scrollToDataForShot(_ proxy: ScrollViewProxy) async {
        guard LaunchOptions.opensData else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs * 2))
        proxy.scrollTo(Self.dataAnchor, anchor: .top)
    }

    // MARK: 番茄工作法

    /// 一列：番茄工作法，右邊灰字是現在選的那種，再一個箭頭。點了推進那一頁。
    private var rhythmRow: some View {
        SettingsSection {
            SettingsRow(
                icon: "clock.arrow.circlepath",
                label: Words.rhythm,
                value: Words.restModeTitle(model.state.settings.restMode)
            ) {
                pager.pushed = true
            }
        }
    }

    /// 開發版截圖走查：排版好了、換到設定頁之後再推進去，跟點那一列同一條路。
    /// 支援對話的清單頁也是這樣開（跟點支援那一區的第一列同一條路）。
    private func openRhythmForShot() async {
        guard LaunchOptions.opensRhythm || LaunchOptions.opensSupport else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs * 2))
        if LaunchOptions.opensSupport {
            pager.supportOpen = true
        } else {
            pager.pushed = true
        }
    }

    // MARK: 標籤

    private var types: some View {
        let settings = model.state.settings
        return SettingsSection(title: Words.taskType) {
            ForEach(settings.types) { type in
                typeRow(type)
                SettingsDivider()
            }
            SettingsRow(icon: "plus", label: Words.addType, accessory: .none) {
                Feel.change { _ = model.addType() }
            }
        }
    }

    /// 一個標籤：前面它的色塊、名字、換哪一種物資（部落開著才寫），右邊長度＋箭頭。
    private func typeRow(_ type: TagType) -> some View {
        let goods = goodsLine(type)
        return Button {
            sheet = .tag(type.id)
        } label: {
            HStack(spacing: Tokens.PixelSettings.rowGap) {
                PixelSwatch(
                    color: Tokens.Tomato.fill(model.state.tint(of: type)),
                    size: Tokens.PixelSettings.tagSwatch,
                    edge: Tokens.Pixel.unit
                )
                Text(type.name)
                    .font(Tokens.PixelSettings.rowFont)
                    .foregroundStyle(Tokens.Pixel.ink)
                if let goods {
                    Text(goods).foregroundStyle(Tokens.Pixel.inkSub)
                }
                Spacer(minLength: .zero)
                Text(Words.typeLen(type.len)).foregroundStyle(Tokens.Pixel.inkSub)
                PixelSettingsTail(tail: .push)
            }
            .font(Tokens.PixelSettings.valueFont)
            .padding(.vertical, Tokens.Layout.item)
            .frame(minHeight: Tokens.PixelSettings.tagRowTall)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(WordsPixelSettings.tagSpoken(type, goods: goods))
    }

    /// 「換穀子」：這個標籤專注完換哪一種物資。部落關掉（或沒有那本小本子）就不寫。
    private func goodsLine(_ type: TagType) -> String? {
        guard let tribe, tribe.isOn else { return nil }
        return WordsPixelSettings.tagGoods(TribeRule.goods(TribeRule.god(type.id)))
    }

    @ViewBuilder
    private func sheetBody(_ which: SettingsSheet) -> some View {
        let settings = model.state.settings
        switch which {
        case let .tag(id):
            if let type = settings.types.first(where: { $0.id == id }) {
                TagEditor(type: type, canDelete: settings.types.count > 1) { sheet = nil }
            }
        case .restShort:
            RestShortSheet()
        case .restLong:
            RestLongSheet()
        }
    }

    // MARK: 手感、開發

    /// 只剩部落的開關（傾斜那一列 12-22 跟著番茄堆從首頁拿下來，設定值留著沒動）。
    /// 遊戲層：關掉後主畫面沒有部落的場景、出門膠囊、時代鈕，休息畫面那張卡也不畫；蓋過的留著。
    /// 整區包在裡面：沒有那本小本子時不會剩一個空的區。
    @ViewBuilder private var feel: some View {
        if let tribe {
            SettingsSection(title: Words.feel) {
                SettingsToggle(icon: "tent", label: WordsTribeUI.title, isOn: tribe.isOn) { isOn in
                    tribe.isOn = isOn
                }
            }
        }
    }

    /// 開發期才有的測試模式開關（正式 build 整區不畫）。
    @ViewBuilder private var developer: some View {
        #if DEBUG
            SettingsSection(title: Words.devSection) {
                SettingsToggle(
                    icon: "hammer",
                    label: Words.testModeRow,
                    isOn: model.state.settings.demo
                ) { isOn in
                    model.update { $0.demo = isOn }
                }
            }
        #endif
    }
}
