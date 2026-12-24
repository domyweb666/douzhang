import SwiftUI

/// 更新提示模組（UpdateNotice 資料夾）在專注部落的這一份設定與接法。
/// 模組本身不認得這個 app；app 的名字、顏色、字、什麼時候不要打擾，都從這裡給。
extension UpdateNoticeConfig {
    static let douzhang = UpdateNoticeConfig(
        bundleId: "org.domyweb.douzhang",
        country: "tw",
        keyPrefix: "updateNotice",
        appName: Words.appName
    )
}

extension UpdateNoticeStyle {
    /// 每次讀都重新拿顏色：換主題後提示卡跟著換。
    /// 介面改版 DD6：模組只收顏色、字、間距與一個圓角，所以這裡給羊皮紙的顏色、粗字、圓角給 0；
    /// 像素框的線、按鈕下緣的凸起、方的按鈕模組收不下（按鈕在模組裡寫死是膠囊），沒做。
    static var douzhang: UpdateNoticeStyle {
        UpdateNoticeStyle(
            textPrimary: Tokens.Pixel.ink,
            textSecondary: Tokens.Pixel.inkSub,
            accent: Tokens.Pixel.main,
            onAccent: Tokens.Pixel.onMain,
            surface: Tokens.Pixel.parch,
            fill: Tokens.Pixel.parchLo,
            scrim: Tokens.Colors.shadow.opacity(Tokens.RackMenu.scrim),
            title: Tokens.Fonts.section.weight(.heavy),
            body: Tokens.Fonts.body,
            button: Tokens.Pixel.fontBig,
            pad: Tokens.Space.screen,
            gap: Tokens.Space.card,
            itemGap: Tokens.Space.s,
            radius: .zero,
            buttonHeight: Tokens.Shape.tapPrimary,
            tapMin: Tokens.Shape.tapMin,
            pressedOpacity: Tokens.Opacity.pressed,
            motion: Tokens.Motion.transition
        )
    }
}

/// 掛在 RootView 最外層一次：畫提示、資料讀好之後查一次、計時中與鈴響時先不打擾。
struct UpdateNoticeHost: ViewModifier {
    @Environment(AppModel.self) private var model
    @Environment(UpdateNoticeCenter.self) private var center

    /// 計時中不跳更新提示，等鈴響收下或回到首頁再顯示；聚焦模式（橫放的整頁時鐘）也算
    private var busy: Bool {
        model.phase == .focus || model.phase == .bell || model.zenOn
    }

    func body(content: Content) -> some View {
        content
            .updateNotice(style: .douzhang)
            .onChange(of: busy, initial: true) { _, next in
                center.isHeld = next
            }
            .task(id: model.loaded) { await start() }
    }

    private func start() async {
        guard model.loaded else { return }
        // 開發版截圖走查：指定了就直接擺出那個畫面，不真的查
        if LaunchOptions.showsUpdateOffer {
            await center.simulateOffer()
            return
        }
        if LaunchOptions.showsWhatsNew {
            center.simulateUpdated()
            return
        }
        // 截圖走查與單元測試不連網：畫面要每次都一樣
        guard !LaunchOptions.isScripted else { return }
        // 本來就有紀錄的人是舊使用者：第一次裝到有這個模組的版本，也看得到那一版的新功能頁
        await center.launch(hasExistingData: !model.state.days.isEmpty)
    }
}
