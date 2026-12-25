import SwiftUI
import UIKit

/// 最外層：中階的羊皮紙鋪滿（介面改版 DD8，跟番茄架、科技樹、設定自己鋪的同一個色），
/// 上面是狀態那幾行，下面依現在哪一態換畫面。
/// 聚焦模式是橫放的整頁時鐘；其他時候是左右滑的三頁。鈴響也在主畫面那一頁（HomeRunPage）：
/// 換成另一頁的話場景會重建，響的那一刻畫面就跳了。
struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var shop

    var body: some View {
        ZStack {
            Tokens.Pixel.parch.ignoresSafeArea()
            if model.zenOn, let run = model.state.focusRun {
                FocusScreen(run: run, type: Machine.typeOf(model.state, run.typeId))
            } else if model.loaded {
                VStack(spacing: .zero) {
                    StatusLines()
                    PagerView()
                }
            }
        }
        // 震動只留給有意義的那幾刻：響了、收下、拿掉東西、出錯。切換選項的輕觸在各自的元件上
        .haptic(.success, trigger: model.pulses.kept)
        .haptic(.success, trigger: model.pulses.rang)
        .haptic(.impact(weight: .light), trigger: model.pulses.removed)
        .haptic(.error, trigger: model.saveFailed) { $0 }
        .haptic(.error, trigger: model.backupProblem) { $0 != nil }
        // 買了才准同步、擋 app、聚焦、換主題；退款只停這幾樣，番茄與開關都不動（選的主題留著，畫面先回藕紫）
        .onChange(of: shop.status, initial: true) { _, status in
            model.setFull(status)
            ThemeState.shared.setStatus(status)
        }
        .modifier(CloudAsk())
        // App Store 有新版本的提示、更新後第一次打開的「新功能」頁（計時中與鈴響時先不跳）
        .modifier(UpdateNoticeHost())
        // 新拿到的成就從最上面滑下來（聚焦模式也照跳：幾秒就收，不擋時鐘）
        .achievementBanner()
    }
}

/// 最上面那幾行狀態：本機檔讀不懂、存不進去、計時中與鈴響時通知沒開。都沒有就什麼都不佔。
struct StatusLines: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Space.s) {
            if model.unreadable {
                dangerLine(Words.importUnreadable)
            }
            if model.saveFailed {
                dangerLine(Words.saveFailed)
            }
            // 鈴響時也留著：響的那一刻少一行，整頁會往上跳
            if model.notif == .denied, model.phase == .focus || model.phase == .bell {
                notificationOff
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Tokens.Space.screen)
    }

    private func dangerLine(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Fonts.caption)
            .foregroundStyle(Tokens.Colors.danger)
            .padding(.top, Tokens.Space.s)
    }

    /// 通知被拒：一行狀態（不是錯誤）＋去系統設定的路。只在計時中與鈴響時顯示，不再跳任何框。
    private var notificationOff: some View {
        HStack {
            Text(Words.notificationOffLine)
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            TextButton(label: Words.openNotifications) { SystemSettings.openNotifications() }
        }
    }
}

/// 帶使用者去系統設定裡番茄帳的那一頁。
enum SystemSettings {
    static func openNotifications() {
        guard let url = URL(string: UIApplication.openNotificationSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

/// 左右滑三頁（番茄架在左、主畫面在中、設定在右）。原本下面的懸浮分頁列 12-13 拿掉；
/// 同一天加過三個小圓點，多米說礙眼也拿掉了（大家知道左右滑），畫面上沒有換頁提示。
/// 讀屏的人靠三指左右滑、動作轉輪換頁（PagerVoiceOver）。計時中與鈴響時鎖在主畫面：
/// 不能滑，讀屏的換頁動作也不動。
struct PagerView: View {
    @Environment(AppModel.self) private var model
    @State private var pager = PagerMotion()

    var body: some View {
        @Bindable var model = model
        let running = model.phase == .focus || model.phase == .bell
        ScrollView(.horizontal) {
            HStack(spacing: .zero) {
                page(RackScreen(), .rack)
                page(HomeScreen(), .home)
                page(SettingsScreen(), .settings)
            }
            .scrollTargetLayout()
            .background(PromptTouches())
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $model.page)
        .modifier(PagerWatch(pager: pager))
        .environment(pager)
        // 一開始停在中間那頁（主畫面）
        .defaultScrollAnchor(.center)
        .scrollIndicators(.hidden)
        // 計時中與鈴響時、設定推進番茄工作法或支援對話那頁時不能滑（那頁左緣滑是返回）
        .scrollDisabled(running || pager.locked)
        .modifier(PagerVoiceOver(locked: running || pager.locked))
        // 只有支援對話打開時三頁不理鍵盤，由 KeyboardRoom 自己抬（少了這行它量到的底邊會跟鍵盤一樣高）；
        // 計時中與鈴響時也不理：打字都在半頁裡，後面的部落不能跟著鍵盤動。其他時候照系統原本的讓法
        .ignoresSafeArea(.keyboard, edges: pager.supportOpen || running ? .bottom : [])
        // 換頁輕震一下（原本掛在分頁列上，滑過去也震）
        .haptic(.selection, trigger: model.page)
        .task {
            // 開發版截圖走查指定了別頁：第一次排版一律停在中間，排好之後再換過去
            let target = LaunchOptions.page
            if target != .home {
                try? await Task.sleep(for: .milliseconds(Params.tickMs))
                model.page = target
            }
        }
    }

    private func page(_ content: some View, _ page: Page) -> some View {
        content
            .padding(.horizontal, Tokens.Space.screen)
            .containerRelativeFrame(.horizontal)
            .id(page)
    }
}

/// 讀屏的人原本靠分頁列換頁：拿掉之後，三指左右滑換到隔壁那頁，
/// 或在動作轉輪選「番茄架」「種番茄」「設定」直接跳過去。
struct PagerVoiceOver: ViewModifier {
    @Environment(AppModel.self) private var model
    var locked: Bool

    func body(content: Content) -> some View {
        content
            .accessibilityScrollAction { edge in
                switch edge {
                // 三指往左滑＝看右邊那頁（跟系統的分頁捲動一樣）
                case .leading: turn(1)
                case .trailing: turn(-1)
                case .top, .bottom: break
                }
            }
            .accessibilityAction(named: Words.rack) { go(.rack) }
            .accessibilityAction(named: Words.home) { go(.home) }
            .accessibilityAction(named: Words.settings) { go(.settings) }
    }

    private func turn(_ step: Int) {
        go(Page.neighbor(of: model.page, step: step))
    }

    private func go(_ page: Page) {
        guard !locked, page != model.page else { return }
        withAnimation(Tokens.Motion.transition) { model.page = page }
    }
}
