import SwiftUI
import VeggieKit

/// 設定頁現在開著哪張半頁（都是專注節奏那一頁開的；標籤的編輯 GG3 搬到主畫面的標籤半頁）。
enum SettingsSheet: Identifiable, Hashable {
    case restShort, restLong

    var id: Self {
        self
    }
}

/// 設定（介面以玩法重排 GG1 起掛在地窖裡，叫過「行囊」，12-28 改回來；CellarScreen 的外框包著）。順序照多米 iOS 開發準則 3-3：
/// 成就卡（12-28 照豆鍵放回來，日記最上面的「貼紙」也留著）→ 主題卡 → app 專屬（節奏、專注、手感）→ 一般 → 資料（清除排最後）→ 購買 → 支援 → 關於 → 頁尾。
/// 列的樣子與全家共用的字來自 VeggieKit，顏色與字級在最外層用 veggieStyle 給一次。
/// 改完立刻生效（下一拍就讀新設定）。卡片下不放常駐說明，只有出錯與結果才出現一行（3-4）。
/// 番茄工作法只留一列，點了用 NavigationStack 推進一頁（SettingsRhythmPage）；推進哪一頁記在 PackRoute，
/// 離開設定就退回第一層。這一層的導覽列藏起來，標題照舊用 PageTitle。
struct SettingsScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var shop
    @Environment(PackRoute.self) private var route
    @Environment(TribeBook.self) private var tribe: TribeBook?
    @State private var sheet: SettingsSheet?

    var body: some View {
        @Bindable var route = route
        NavigationStack {
            list
                // 推進去那頁的返回鍵寫「設定」；這一層導覽列藏著，看不到這個標題
                .navigationTitle(WordsCellar.pack)
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(isPresented: $route.pushed) {
                    SettingsRhythmPage { sheet = $0 }
                }
                // 支援那一區的「支援對話」列推進來的「我的回報」清單
                .navigationDestination(isPresented: $route.supportOpen) {
                    if let chat = SupportChatSetup.config {
                        SupportChatPage(config: chat)
                    }
                }
                .navigationDestination(isPresented: $route.guideOpen) { SettingsGuidePage() }
                .navigationDestination(isPresented: $route.newsOpen) { SettingsNewsPage() }
        }
        // 支援對話的輸入列在最下面：鍵盤出來時整疊抬到鍵盤上緣
        .modifier(KeyboardRoom(active: route.supportOpen))
        // 半頁掛在整個 NavigationStack 外面：推進去那頁開短休息、長休息也從這裡開
        .sheet(item: $sheet) { which in sheetBody(which) }
        .veggieStyle(.pixel)
        .task { await pushForShot() }
    }

    private var list: some View {
        VStack(spacing: .zero) {
            PageTitle(text: WordsCellar.pack)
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
                SettingsAchievements()
                // 主題卡：七個圓片點一下就換（12-13 晚上設計稿 M，從「一般」那一列搬上來）
                SettingsThemeCard()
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
        let spot = LaunchOptions.opensDataRows ? SettingsData.paidAnchor : Self.dataAnchor
        proxy.scrollTo(spot, anchor: .top)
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
                route.pushed = true
            }
        }
    }

    /// 開發版截圖走查：排版好了、換到設定頁之後再推進去，跟點那一列同一條路。
    /// 支援那一區的支援對話、使用說明、新功能也是這樣開。
    private func pushForShot() async {
        guard let push = LaunchOptions.settingsPush else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs * 2))
        switch push {
        case .rhythm: route.pushed = true
        case .support: route.supportOpen = true
        case .guide: route.guideOpen = true
        case .news: route.newsOpen = true
        }
    }

    // MARK: 半頁

    @ViewBuilder
    private func sheetBody(_ which: SettingsSheet) -> some View {
        switch which {
        case .restShort:
            RestShortSheet()
        case .restLong:
            RestLongSheet()
        }
    }

    // MARK: 手感、開發

    /// 只剩部落的開關（傾斜那一列 12-22 跟著番茄堆從首頁拿下來，設定值留著沒動）。
    /// 遊戲層：關掉後主畫面沒有部落的場景、時代鈕，休息畫面那張卡也不畫；蓋過的留著。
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
