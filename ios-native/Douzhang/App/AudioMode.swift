import AVFoundation

/// 音訊模式全 app 只有一份，統一在這裡切。
/// 音效那組：靜音鍵撥到靜音就不響、不在背景播。白噪音那組：靜音也播、在背景也播。
/// 兩組都跟別的 app 的聲音混在一起：使用者自己在放的音樂不會被番茄帳打斷。
enum AudioMode {
    /// 切模式、讀音檔、播、停都排在這一條，照叫的順序一件一件做，主執行緒不等。
    /// 切模式要等系統的音訊服務回話，一次可以卡零點幾秒：結束一顆回待機時，
    /// 「結束這顆？」那張半頁就是凍在這裡，收下去的動畫整段沒了（QC-0008 第 61 筆）。
    /// 只排一條是為了順序：先切到白噪音那組才播；先停白噪音才切回音效那組。
    static let queue = DispatchQueue(label: "org.domyweb.douzhang.audio", qos: .userInitiated)

    /// 白噪音正在播：這時音效不准把模式切回去。只在上面那條佇列讀寫
    static var ambiencePlaying = false

    /// 只在佇列上叫。
    static func useEffects() {
        if ambiencePlaying {
            return
        }
        apply(.ambient)
    }

    /// 只在佇列上叫。
    static func useBackground() {
        apply(.playback)
    }

    private static func apply(_ category: AVAudioSession.Category) {
        let session = AVAudioSession.sharedInstance()
        // 切不成（別的 app 佔著）就照原本的模式播，不擋計時
        try? session.setCategory(category, options: [.mixWithOthers])
        try? session.setActive(true)
    }
}
