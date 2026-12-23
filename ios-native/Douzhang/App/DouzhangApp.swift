import SwiftUI
import VeggieKit

@main
struct DouzhangApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    /// 卡片上的開始鈕也要找得到同一份（AppModel+Live）
    @State private var model = AppModel.main
    @State private var shop = Purchases()
    @State private var updates = UpdateNoticeCenter(config: .douzhang)
    /// 遊戲層「部落」存在手機上的那一點點（蓋了幾棟、開關）
    @State private var tribe = TribeBook.standard()
    /// 村民出門的紀錄（12-24 起村民不出門了，不再記新的）：存檔、備份、iCloud 照樣讀、照樣帶，
    /// 以前多搬回來的物資也從這裡算
    @State private var trips = TripBook.standard()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(shop)
                .environment(updates)
                .environment(tribe)
                .environment(trips)
                .task {
                    // 先接上兩本小本子再讀檔：第一趟同步、匯出、自動備份就帶著擺法與出門紀錄
                    model.attach(tribe)
                    model.attach(trips)
                    await model.run()
                }
                .task { shop.start() }
                // 支援對話有沒有新回覆問一次（還沒送過訊息就不連網）
                .task { await SupportChatSetup.refreshUnread() }
                // 外觀設在視窗上，所以等畫面出來才套
                .onAppear { Appearance.stored.apply() }
                // 音檔先讀好：第一次「咚」、第一次試聽音量才響得出來（原本是番茄堆順便讀的）
                .onAppear { _ = FeelSounds.shared }
        }
        .onChange(of: scenePhase) { _, next in
            switch next {
            case .active:
                model.becameActive()
                Task { await shop.refresh() }
                Task { await SupportChatSetup.refreshUnread() }
            case .background:
                // 存檔在背景寫：進背景就可能被系統收掉，還沒落地的當場寫完
                model.flushSaves()
                model.cloud.enteredBackground()
            default:
                break
            }
        }
    }
}
