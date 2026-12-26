import SwiftUI
import UIKit

/// 最外層：中階的羊皮紙鋪滿（介面改版 DD8，跟番茄架、科技樹、設定自己鋪的同一個色），
/// 上面是狀態那幾行，下面依現在哪一態換畫面。
/// 聚焦模式是橫放的整頁時鐘；其他時候是地面與地窖那一層（StrataView）。鈴響也在主畫面那一頁（HomeRunPage）：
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
                    // 下地窖時主畫面會往上移過這幾行：這幾行留在最上面
                    StatusLines()
                        .zIndex(1)
                    StrataView()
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

    /// 計時中、鈴響時通知沒開。鈴響時也留著：響的那一刻少一行，整頁會往上跳
    private var isMuted: Bool {
        model.notif == .denied && (model.phase == .focus || model.phase == .bell)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Space.s) {
            if model.unreadable {
                dangerLine(Words.importUnreadable)
            }
            if model.saveFailed {
                dangerLine(Words.saveFailed)
            }
            if isMuted {
                notificationOff
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Tokens.Space.screen)
        // 跟最外層同一個底色：平常看不出來，主畫面往上移過去時才擋得住。沒有字就不鋪，不蓋到狀態列後面的天空
        .background {
            if model.unreadable || model.saveFailed || isMuted {
                Tokens.Pixel.parch.ignoresSafeArea(edges: .top)
            }
        }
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

/// 地面與地窖（介面以玩法重排 GG1，取代原本左右滑的三頁）：主畫面永遠掛著；
/// 不在地面時（model.page 不是 home）整個畫面往上移，地窖接在土層下面跟著上來（II「乙」，StrataStack）。
/// 用同一層換畫面，不用整頁蓋上來：最外層的成就橫幅、存檔失敗那幾行、更新提示、iCloud 詢問照常；
/// 開始計時、響了只要 page 回 home 就回地面（AppModel.enter），計時中與鈴響時地窖的入口不在畫面上。
/// 怎麼走看 glide，不直接看 page：page 變了才排一趟，途中又變就從當下的位置再排。
/// 部落共用的那一份（TribeDesk）與行囊推進哪一頁（PackRoute）由這裡拿著往下傳：
/// 主畫面、地窖、掛在主畫面上的半頁都讀得到。
struct StrataView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 部落的畫面共用的那一份（算好的內容、開著哪塊地、那句話）。
    /// 這一份不算地圖（12-24 退場），以前多搬回來的物資單獨算。什麼時候重算由 HomeTribe 管
    @State private var desk = TribeDesk(mapped: false)
    @State private var route = PackRoute()
    /// 地窖裡先掛著的舊紀錄、舊分析畫的那份資料：放在這裡，進出地窖、換分頁不用把全部的紀錄再走一遍
    @State private var seen = RackSeen()
    @State private var glide = StrataGlide(isBelow: false)
    /// 量到的兩條線（這一層自己的座標）：主畫面土層的上緣、地窖草地的下緣。
    /// 字放大、小手機、上面多一行狀態時跟著變；地窖還沒出現過就先用排版的數字
    @State private var deckTop: Double?
    @State private var turfLine = Double(Tokens.Cellar.turfLine)

    private var place: StrataPlace {
        StrataPlace(glide: glide, deep: max(0, (deckTop ?? turfLine) - turfLine))
    }

    var body: some View {
        let running = model.phase == .focus || model.phase == .bell
        let below = model.page != .home
        StrataStack(
            place: place,
            ground: HomeScreen()
                .padding(.horizontal, Tokens.Space.screen)
                // 地窖開著：主畫面不給讀屏念、不收點擊（部落的走動自己看 model.page 停）
                .accessibilityHidden(below)
                .allowsHitTesting(!below),
            cellar: CellarScreen(seen: seen)
                .accessibilityHidden(!below)
                .allowsHitTesting(below)
        )
        .backgroundPreferenceValue(HomeFramesKey.self) { frames in
            StrataRuler(anchor: frames.stage) { deckTop = $0 }
        }
        .backgroundPreferenceValue(CellarTurfKey.self) { turf in
            StrataRuler(anchor: turf) { turfLine = $0 }
        }
        .environment(\.strata, place)
        .environment(desk)
        .environment(route)
        // 只有支援對話打開時這一層不理鍵盤，由 KeyboardRoom 自己抬（少了這行它量到的底邊會跟鍵盤一樣高）；
        // 計時中與鈴響時也不理：打字都在半頁裡，後面的部落不能跟著鍵盤動。其他時候照系統原本的讓法。
        // 進出地窖的路上也不理：開著鍵盤按「地面」，支援對話當場退回去、鍵盤慢慢收，要走的距離會跟著變
        .ignoresSafeArea(
            .keyboard,
            edges: route.supportOpen || running || glide.isMoving ? .bottom : []
        )
        // 進出地窖、換分頁輕震一下（原本是左右滑換頁那一下）
        .haptic(.selection, trigger: model.page)
        .onChange(of: model.page, initial: true) { old, page in
            // 離開行囊：推進去的那頁退回第一層
            route.moved(to: page)
            travel(to: page, isFirst: old == page)
        }
        .task(id: glide.start) { await settle() }
        .task { await openForShot() }
    }

    /// 排一趟。一出現就在地窖的（isFirst）直接停在那裡，不演。
    private func travel(to page: Page, isFirst: Bool) {
        let below = page != .home
        guard below != glide.isBelow else { return }
        glide = isFirst
            ? StrataGlide(isBelow: below)
            : glide.turned(below: below, now: Self.now, isStill: reduceMotion)
    }

    /// 走完了就停好：回到地面的這時候才把地窖拿掉。途中又換方向的由下一趟自己收。
    private func settle() async {
        guard glide.isMoving else { return }
        let left = glide.ends - glide.past(at: Self.now)
        try? await Task.sleep(for: .seconds(max(0, left)))
        guard !Task.isCancelled else { return }
        glide = glide.settled
    }

    private static var now: Double {
        Date.now.timeIntervalSinceReferenceDate
    }

    /// 開發版截圖走查指定了別頁：第一次排版一律在地面，排好之後再換過去。直接停在那裡，不演。
    private func openForShot() async {
        let moment = LaunchOptions.cellarMoment
        let target = moment == nil ? LaunchOptions.page : .store
        guard target != .home else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs))
        glide = moment.map { StrataGlide.posed($0) } ?? StrataGlide(isBelow: true)
        model.page = target
    }
}
