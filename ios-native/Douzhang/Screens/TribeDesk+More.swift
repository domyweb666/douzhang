import Foundation

/// 最上面那句話。id 每講一句加 1：同一句連講兩次也算新的。
struct TribeToast: Equatable, Identifiable {
    var id: Int
    var text: String
}

/// 哪一種物資的數字要跳一下。seq 每次加 1：同一種連跳兩次也算新的。
struct TribeBump: Equatable {
    /// 物資的 rawValue（TribeStock.id）；nil＝每一種都跳
    var goods: String?
    var seq: Int
}

/// 收下的物資還有幾份在半空中（left）。parts 是這趟帶回來的每一種，照落地的先後。
struct TribeOwing: Equatable {
    var parts: [GroveShare]
    var left: Int

    /// 先落地的是前面那幾種，所以半空中的從後面算起。
    func left(_ goods: TribeGoods) -> Int {
        var air = left
        var found = 0
        for part in parts.reversed() {
            let count = min(air, part.amount)
            air -= count
            found += part.goods == goods ? count : 0
        }
        return found
    }
}

extension TribeDesk {
    /// 剛收下的那趟：收下不到 gainWindowMs 而且這趟還沒講過，就出那句話、那種物資跳一下。不拜。
    func greet(now: Millis) {
        guard hasNews(now: now), let gain = snapshot?.lastGain else { return }
        greeted = gain.key
        nudge(nil)
        say(gainLine(gain))
    }

    /// 剛收下的那趟還沒講、也還沒過太久
    func hasNews(now: Millis) -> Bool {
        guard let gain = snapshot?.lastGain, gain.key != greeted else { return false }
        return now - gain.time < Tokens.TribePage.gainWindowMs
    }

    /// 那種物資的數字往上跳一格。跳完自己把訊號收掉：之後才出現的物資條不會為了舊的再跳一次
    func nudge(_ goods: String?) {
        bumps += 1
        bump = TribeBump(goods: goods, seq: bumps)
        bumping?.cancel()
        bumping = Task {
            try? await Task.sleep(for: .seconds(Tokens.TribePage.bumpKeep))
            if !Task.isCancelled {
                bump = nil
            }
        }
    }
}

/// 部落第二批加在 TribeDesk 上的：這塊地是哪幾趟蓋的、點到精怪。
extension TribeDesk {
    /// 第 plot 塊地是哪幾趟蓋的，新的在前。空地、對不到回空的（算法在規則層）。
    func sources(at plot: Int, state: AppState, book: TribeBook) -> [TribeSource] {
        TribeLand.sources(state, sheet: book.sheet, at: plot, hauled: book.hauled)
    }

    /// 點到還在出沒的精怪：開牠的說明半頁。
    func meet(_ kind: TribeSpiritKind) {
        met = kind
    }

    /// 截圖走查：村民朝第一樣蓋好的東西定格在舉手那一格。
    func pose() {
        let plot = snapshot?.plots.firstIndex { state in
            if case .done = state {
                return true
            }
            return false
        }
        guard let plot else { return }
        bow(at: plot, full: true, shakes: false, hold: true)
    }

    /// 截圖走查：直接在首頁定格的那幾種（收下祭拜、開包、換時代、待機時蓋房子）。有指定、擺好了回 true
    func poseForShot(_ phase: Phase) -> Bool {
        if let moment = LaunchOptions.tribeKneel {
            pose(moment)
            return true
        }
        if let shot = LaunchOptions.tribeSack {
            pose(sack: shot)
            return true
        }
        if let shot = LaunchOptions.tribeEpoch {
            pose(epoch: shot.moment, isStill: shot.isStill)
            return true
        }
        if let moment = LaunchOptions.tribeRaise, !opensWhole(phase) {
            pose(raising: moment)
            return true
        }
        return false
    }
}
