private typealias Art = Tokens.Sunup

/// 按開始時村民停下來、面向左邊看日出，看完從當下的位置走回平常該在的地方（II 第二批甲）。
/// 按下那一刻排好，之後每一格只看時刻算。gait 回 nil＝這個人照平常走。
struct PixelWatchPlan: Equatable {
    /// 一個人：幾秒停下來、停在第幾格、幾秒看完
    struct Seat: Equatable {
        var stops: Double
        var spot: Double
        var quits: Double
    }

    /// 按下的時刻（秒）、排的時候場景橫的幾格
    let start: Double
    let cols: Int
    /// 照村民的編號
    let seats: [Seat]
    /// 這個人不看：剛講完話，另外從講話的地方走回去
    let skipped: Int?
    /// 全部走回去了的時刻；沒有人看是 0。要找追上的時刻，所以先算好
    let ends: Double
    /// 截圖走查用：定格在第幾秒
    var hold: Double?

    init(start: Double, folk: Int, cols: Int, skipped: Int? = nil) {
        self.start = start
        self.cols = cols
        self.skipped = skipped
        let count = min(max(0, folk), TribeRule.folkMax)
        let row = (0 ..< count).map { index -> Seat in
            let stops = Art.lookWait + Double(index) * Art.lookGap
            return Seat(
                stops: stops,
                spot: PixelStroll.col(index, time: start + stops, cols: cols),
                quits: Art.quitWait + Double(index) * Art.quitGap
            )
        }
        seats = row
        let homes = row.indices.filter { $0 != skipped }.map { index -> Double in
            PixelWatchPlan.home(row[index], cols: cols).ends { past in
                PixelStroll.col(index, time: start + past, cols: cols)
            }
        }
        ends = homes.max() ?? 0
    }

    /// 這個時刻這個人的樣子；還沒停下來、已經走回去了、不看的是 nil
    func gait(_ index: Int, time: Double) -> PixelGait? {
        guard index != skipped, seats.indices.contains(index) else { return nil }
        let past = hold ?? time - start
        let seat = seats[index]
        guard past.isFinite, past >= seat.stops else { return nil }
        guard past >= seat.quits else {
            return PixelGait(col: seat.spot, move: .stand, isLeft: true)
        }
        let goal = PixelStroll.col(index, time: start + past, cols: cols)
        return PixelWatchPlan.home(seat, cols: cols).gait(index, at: past, goal: goal)
    }

    private static func home(_ seat: Seat, cols: Int) -> PixelHomeward {
        PixelHomeward(from: seat.spot, leaves: seat.quits, pace: PixelDash.pace(cols: cols))
    }
}
