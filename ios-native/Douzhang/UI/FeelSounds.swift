import AVFoundation
import UIKit
import VeggieKit

/// 兩個音效的播放器。讀檔與播都只在音訊那條佇列上，所以可以跨執行緒拿著。
private final class SoundBank: @unchecked Sendable {
    private var pop: AVAudioPlayer?
    /// 「咚」（手感層 12-20）：最低的那個碰撞音放慢了播，不加新音檔
    private var thud: AVAudioPlayer?
    /// 物資一包一包落地：同一個「咚」準備好幾個，輪流播才不會切掉前一聲
    private var knocks: [AVAudioPlayer] = []
    private var turn = 0

    func load() {
        pop = SoundBank.player("pop")
        thud = SoundBank.slowPlayer("hit260", rate: Tokens.Heft.thudRate)
        knocks = (0 ..< Tokens.Heft.knockPlayers).compactMap { _ in
            SoundBank.slowPlayer("hit260", rate: Tokens.Heft.thudRate)
        }
    }

    func playKnock(volume: Float) {
        guard !knocks.isEmpty else { return }
        turn = (turn + 1) % knocks.count
        play(knocks[turn], volume: volume)
    }

    /// 變速要在準備好之前先開。
    private static func slowPlayer(_ name: String, rate: Float) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { return nil }
        let player = try? AVAudioPlayer(contentsOf: url)
        player?.enableRate = true
        player?.prepareToPlay()
        player?.rate = rate
        return player
    }

    private static func player(_ name: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { return nil }
        let player = try? AVAudioPlayer(contentsOf: url)
        player?.prepareToPlay()
        return player
    }

    func playPop(volume: Float) {
        play(pop, volume: volume)
    }

    func playThud(volume: Float) {
        play(thud, volume: volume)
    }

    private func play(_ player: AVAudioPlayer?, volume: Float) {
        guard let player else { return }
        player.volume = volume
        player.currentTime = 0
        player.play()
    }
}

/// 手感層的音效與觸覺：番茄落桌的「咚」、設定裡試聽的「啵」。
/// 聲音音量軸拉到最左時只剩觸覺；觸覺回饋關著就不震。
/// 整個 app 只有一組：開機讀一次音檔、建一次觸覺產生器，之後都拿同一組。
@MainActor
final class FeelSounds {
    static let shared = FeelSounds()

    private let bank = SoundBank()
    /// 音檔讀好了。還沒好就只有觸覺，不排隊補放：晚到的「咚」比沒有更怪
    private var loaded = false
    private let landTap = UIImpactFeedbackGenerator(style: .rigid)

    private init() {
        // 系統的音訊服務重開過，模式與播放器全部作廢：重切、重讀一次
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification,
            object: nil,
            queue: nil
        ) { [bank] _ in
            AudioMode.queue.async {
                AudioMode.useEffects()
                bank.load()
            }
        }
        AudioMode.queue.async { [bank] in
            AudioMode.useEffects()
            bank.load()
            Task { @MainActor in
                self.loaded = true
            }
        }
    }

    /// 按開始，番茄落到桌上的那一下：「咚」一聲配一次震動。volume 給 0 就只震。
    func thud(volume: Double) {
        if volume > 0, loaded {
            let level = Float(volume * Tokens.Heft.thudVolume)
            AudioMode.queue.async { [bank] in bank.playThud(volume: level) }
        }
        // 震的那一刻才看開關：改了立刻生效
        if VeggieHaptics.isEnabled {
            landTap.impactOccurred()
        }
    }

    /// 收下的物資一包落地：跟按開始同一個「咚」。不震，震動由畫面發（TribeRiteFeel）。疊房子也用它（TribeRaiseFeel）。
    func knock(volume: Double) {
        guard volume > 0, loaded else { return }
        let level = Float(volume * Tokens.Heft.thudVolume)
        AudioMode.queue.async { [bank] in bank.playKnock(volume: level) }
    }

    /// 開包的光升一級、稀有的東西亮相：啵一聲。不震，震動由畫面發（TribeRiteFeel）。
    func pop(volume: Double) {
        guard volume > 0, loaded else { return }
        let level = Float(volume)
        AudioMode.queue.async { [bank] in bank.playPop(volume: level) }
    }

    /// 設定裡拉聲音音量軸放手時：啵一聲給人聽聽看多大聲。不震，只是試聽。
    func sample(volume: Double) {
        pop(volume: volume)
    }
}
