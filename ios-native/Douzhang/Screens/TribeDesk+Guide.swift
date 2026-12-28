import Foundation

/// 村民現在講的那一句，與講的時候什麼姿勢。
struct TribeTalk: Equatable {
    var text: String
    var pose: PixelPose
}

/// 新手的前兩趟在畫面上的那幾件事。走到哪一步是規則層算的（TribeGuide）。
extension TribeDesk {
    /// 收下第一趟、地上從來沒動過：空地的＋變金色，休息那頁也直接點地蓋。
    var asksForPlot: Bool {
        if case .plant? = snapshot?.step {
            return true
        }
        return false
    }

    /// 第一樣剛蓋好；開始過下一趟就是 nil。
    var firstBuilt: TribeBuilt? {
        guard !hasMovedOn, case let .next(built)? = snapshot?.step else { return nil }
        return built
    }

    /// 這一態點部落是開整頁：休息的時候，除了新手要蓋第一樣那一步。
    func opensWhole(_ phase: Phase) -> Bool {
        phase == .rest && !asksForPlot
    }

    /// 首頁那個村民現在有話要講。
    var isTalking: Bool {
        switch snapshot?.step {
        case .focus?, .plant?: true
        case .next?: firstBuilt != nil
        case nil: false
        }
    }

    /// 開始下一趟了：「再挑一樣蓋」收掉。不到五分鐘就停的不留紀錄，光看紀錄算不出來，所以記在這裡。
    /// 正在講話的村民走回去，不用跳的；還在拜的訊號收掉。只是把部落關掉的不算。
    /// press 有值＝看著按下去的：接著演太陽下山再升起來（TribeDesk+Sunup）。
    func leftHome(_ phase: Phase, press: HomeIdleFaces? = nil) {
        guard phase == .focus else { return }
        let now = Date.now.timeIntervalSinceReferenceDate
        // cutKneel 會把換頁收掉，先記下轉到哪
        let turned = turn?.past(at: now)
        dropRaising()
        stopBowing()
        // 祭拜演完了、面板可能還停著：下面不一定會走到 cutKneel
        dropSack()
        // 沒有演的放開：天色一格就換，看不出地平線動。有演的天色慢慢變，地動一下看得到，
        // 所以留著，照待機最後那一刻的（那時候量的已經含原本的底，不會比原本的高）
        let line = press.flatMap { $0.frames.floor ?? floor }
        if line != floor {
            floor = line
        }
        if cutEpoch(at: now) {
            // 換時代演到一半：景直接是新的，每個人從當下的位置走回去
        } else if kneel != nil {
            // 還在祭拜：每個人都從當下的位置走回去，不用另外叫講話的那個
            cutKneel()
        } else if isTalking {
            hush()
        }
        var isNext = false
        if case .next? = snapshot?.step {
            isNext = true
        }
        if hasMovedOn != isNext {
            hasMovedOn = isNext
        }
        if let press {
            beginSunup(press, turned: turned, at: now)
        }
    }

    /// 話講完了：村民從講話的地方走回平常走到的地方，走完把記號清掉。
    func hush(now: Double = Date.now.timeIntervalSinceReferenceDate) {
        hushed = now
        hushing?.cancel()
        hushing = Task {
            try? await Task.sleep(for: .seconds(Tokens.TribeArt.leaveTime))
            if !Task.isCancelled {
                hushed = nil
            }
        }
    }

    /// 首頁那個村民現在講哪一句。goods 是待機選著的標籤換的物資；休息那頁沒有「開始」，第一句不講。
    func talk(goods: TribeGoods, isResting: Bool) -> TribeTalk? {
        switch snapshot?.step {
        case .focus?:
            isResting ? nil : TribeTalk(text: WordsTribeGuide.focus(goods), pose: .walk)
        case .plant?:
            TribeTalk(text: WordsTribeGuide.plant, pose: .raise)
        case .next?:
            firstBuilt.map { _ in
                let item = snapshot?.grove.next.item
                return TribeTalk(text: WordsTribeGuide.next(item), pose: .raise)
            }
        case nil:
            nil
        }
    }
}
