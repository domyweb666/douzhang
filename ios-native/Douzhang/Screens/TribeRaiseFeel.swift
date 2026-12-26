import SwiftUI

/// 疊房子的聲音，與登記這個場景現在看得到、會動（TribeDesk.watch）。掛在部落的場景上（TribeYard）。
/// 每放一層輕輕敲一下，蓋好一聲比較大；蓋好的輕震照舊由 TribeYard 發（TribeDesk.finished）。
/// 沒登記（減少動態、看不到、計時中）就不疊，當場蓋好，也沒有這幾聲。
struct TribeRaiseFeel: ViewModifier {
    var desk: TribeDesk
    /// 這個場景收不收點擊（TribeYard.active）
    var active: Bool
    var paused: Bool
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var seat = UUID()

    private var watches: Bool {
        active && !paused && !reduceMotion && scenePhase != .background
    }

    /// 只是看不到了：房子真的蓋好了，那句話照講。又開始計時的不講
    private var speaks: Bool {
        model.phase == .idle || model.phase == .rest
    }

    func body(content: Content) -> some View {
        content
            .onAppear { desk.watch(seat, isOn: watches) }
            .onDisappear { desk.watch(seat, isOn: false, speaks: speaks) }
            .onChange(of: watches) { _, isOn in
                desk.watch(seat, isOn: isOn, speaks: speaks)
            }
            .onChange(of: desk.raising.knock) { _, knock in
                guard watches, let knock else { return }
                let loud = knock.isDone ? 1 : Tokens.Layers.knockLoud
                FeelSounds.shared.knock(volume: model.knockVolume * loud)
            }
    }
}

extension AppModel {
    /// 「咚」多大聲。背景音開著時不出聲，跟按開始那一下同一個規則：那時的音訊模式不看靜音鍵
    var knockVolume: Double {
        let settings = state.settings
        return settings.ambience == .off ? settings.soundVolume : 0
    }
}
