import SwiftUI

/// 收下祭拜的第幾包落地了。start 是哪一場：連收兩趟，兩場的第一包也算不同的。
struct TribeStrike: Equatable {
    var start: Double
    var index: Int
}

/// 收下祭拜叫畫面發的那幾下，變了才發：第幾包落地了、第一包落地幾次了、最後一拜幾次了、
/// 有沒有一包正跳進地窖。
/// 第一包自己數：主執行緒卡住時 struck 會從沒有直接變成第二包，看它的話第一包那一震就不見了。
struct TribeRitePulse: Equatable {
    var struck: TribeStrike?
    var landed = 0
    var bowed = 0
    var cellarDips = false
}

/// 收下祭拜的震動與聲音（HH）：第一包落地輕震一次、最後一拜額頭貼地更輕地震一次，
/// 每一包落地響一聲、越後面越小聲。時刻照 PixelRiteBeat，TribeDesk 到時候改數字，這裡只管發。
/// 掛在部落的場景上（TribeYard），看 presents 不看 active：休息那頁是鎖著的，照樣要震。
/// 被收掉（又開始計時、進背景、進地窖）之後還沒到的都不會來；減少動態沒有落地也沒有這幾下。
struct TribeRiteFeel: ViewModifier {
    var desk: TribeDesk
    var presents: Bool
    @Environment(AppModel.self) private var model

    func body(content: Content) -> some View {
        content
            .haptic(.impact(weight: .light), trigger: desk.feel.landed) { _ in presents }
            .haptic(.impact(flexibility: .soft), trigger: desk.feel.bowed) { _ in presents }
            .onChange(of: desk.feel.struck) { _, strike in
                guard presents, let strike else { return }
                let loud = PixelRiteBeat.loud(strike.index)
                FeelSounds.shared.knock(volume: model.knockVolume * loud)
            }
    }
}
