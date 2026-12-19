import SwiftUI
import VeggieKit

@main
struct DouzhangApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    /// 卡片上的開始鈕也要找得到同一份（AppModel+Live）
    @State private var model = AppModel.main
    @State private var shop = Purchases()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(shop)
                .task { await model.run() }
                .task { shop.start() }
                // 支援對話有沒有新回覆問一次（還沒送過訊息就不連網）
                .task { await SupportChatSetup.refreshUnread() }
                // 外觀設在視窗上，所以等畫面出來才套
                .onAppear { Appearance.stored.apply() }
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
