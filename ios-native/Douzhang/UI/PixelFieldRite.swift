import SwiftUI

/// 場景裡的小拜：收到拜的訊號開始播、又開始計時走回去、播完收掉，還有會動的那一層多久重畫一次。
extension PixelField {
    /// 現在在播的那一次：外面的訊號還是同一個 seq 才算。又開始計時、正在走回去的，訊號已經收掉了照樣畫完
    func playing(_ grid: PixelFieldGrid) -> PixelRite? {
        guard let began else { return nil }
        let isOn = !skipsRites && worship?.seq == began.worship.seq
        guard isOn || began.isCut else { return nil }
        return rite(began.worship, start: began.start, grid: grid)
    }

    private func rite(
        _ worship: PixelWorship,
        start: Double,
        grid: PixelFieldGrid
    ) -> PixelRite {
        let width = PixelArtSpirits.villager.width
        let target = worship.plot.map { grid.share(under: $0, width: width) }
        return PixelRite(
            worship: worship,
            start: start,
            target: target ?? Tokens.TribeArt.skyShare
        )
    }

    func begin(from old: Int?, to new: Int?, grid: PixelFieldGrid) {
        let now = Date.now.timeIntervalSinceReferenceDate
        guard let new, let worship else {
            // 訊號被收掉（又開始計時）：從當下的位置走回去。剛講完話的那個另外走（PixelFolkGait）；
            // 開始拜之前就講完的已經歸小拜管，跟大家一起走回去
            let isApart = hushed.map { $0 >= began?.start ?? 0 } ?? false
            began = began?.cut(at: now, without: isApart ? 0 : nil)
            if began != nil {
                busyWatch = watch?.start
            }
            return
        }
        guard new == worship.seq, PixelFolk.begins(worship, after: old, isSkipped: skipsRites)
        else {
            began = nil
            return
        }
        began = PixelBegan(
            rite(worship, start: now, grid: grid),
            count: max(talk == nil ? 0 : 1, folk),
            cols: grid.cols,
            isStill: reduceMotion,
            after: began,
            walker: hushed.flatMap { PixelTalkMath.walker(since: $0, time: now, cols: grid.cols) }
        )
    }

    /// 現在在演的看日出；按下的時候還在小拜的那一次不演
    var watching: PixelWatchPlan? {
        busyWatch == watch?.start ? nil : watch
    }

    /// 走回去的時候畫得少一點，全部走回去了把狀態清掉。
    /// 換了一次或被收掉，這個 task 會被取消，新的那次自己再等
    func finish() async {
        guard let current = began, !current.worship.hold else { return }
        let run = Date.now.timeIntervalSinceReferenceDate - current.start
        let past = min(current.ends, max(0, run))
        let calms = max(past, current.calms)
        try? await Task.sleep(for: .seconds(calms - past))
        guard !Task.isCancelled, began?.mark == current.mark else { return }
        began?.isCalm = true
        try? await Task.sleep(for: .seconds(max(0, current.ends - calms)))
        guard !Task.isCancelled, began?.mark == current.mark else { return }
        began = nil
    }

    /// 會動的那一層平常多久重畫一次：蓋房子（灰、光點）與跳、跑、拜那段最快，走回去少一點
    func frontGap(isLeaving: Bool, isRiting: Bool) -> Double {
        let usual = PixelKneelPlay.gap(
            kneel,
            isWalking: isLeaving || hushed != nil,
            isRiting: isRiting,
            isFocusing: isSlow
        )
        if build != nil {
            return min(usual, Tokens.Glow.busyBeat)
        }
        if let epoch {
            // 跪拜那一份可能已經慢下來了，換時代的歡呼與煙火還要每一格都畫
            return min(usual, epoch.paces.isCalm ? Tokens.Glow.calmBeat : Tokens.Glow.busyBeat)
        }
        if watching != nil {
            // 計時中畫得少，走回去會一頓一頓
            return min(usual, Tokens.Glow.calmBeat)
        }
        guard isRiting, let began, began.plan != nil else { return usual }
        return min(usual, began.isCalm ? Tokens.Glow.calmBeat : Tokens.Glow.busyBeat)
    }
}
