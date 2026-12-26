import Foundation

private typealias Art = Tokens.Stroll

/// 一個村民這一格畫哪張圖。front、raise、bow 是正面的（PixelArt.folk），其他是側面的（PixelArtRite）。
enum PixelMove: CaseIterable {
    case front, raise, bow
    case stand, step, runWide, runNarrow
    case kneel, praise, lean, down
}

/// 一個村民這一格在哪、什麼動作、朝哪邊、離地幾格。
/// col 是站著時身體的左邊在第幾格；跪著的圖比較寬，左邊在第幾格問 left。
struct PixelGait: Equatable {
    var col: Double
    var move: PixelMove
    var isLeft = false
    var lift = 0

    /// 這張圖（width 格寬）的左邊在第幾格：對到整格、不出畫面。
    /// 比站著寬的那幾張膝蓋往後多一格，手往前伸
    func left(width: Int, cols: Int) -> Int {
        let room = max(0, cols - width)
        guard col.isFinite else { return 0 }
        let spot = Int(min(Double(max(0, cols)), max(0, col)).rounded())
        guard width > Tokens.Kneel.body else { return min(room, spot) }
        let wide = isLeft ? spot + Tokens.Kneel.body + 1 - width : spot - 1
        return min(room, max(0, wide))
    }
}

/// 村民平常怎麼走：側身、會停下來站一下、步子各走各的。
/// 跟 PixelFolk 一樣只看傳進來的時刻算，不讀時鐘、不用亂數、不存狀態。
enum PixelStroll {
    /// 走到橫的幾成（0 貼左、1 貼右）
    static func share(_ index: Int, time: Double) -> Double {
        guard time.isFinite else { return 0 }
        let turn = time * 2 * Double.pi / Art.ebbLap + Double(index) * Art.ebbPhase
        return PixelFolk.walk(index: index, time: time + Art.ebb * sin(turn))
    }

    /// 身體的左邊在第幾格
    static func col(_ index: Int, time: Double, cols: Int) -> Double {
        share(index, time: time) * Double(max(0, cols - Tokens.Kneel.body))
    }

    static func gait(_ index: Int, time: Double, cols: Int) -> PixelGait {
        guard time.isFinite else { return PixelGait(col: 0, move: .front) }
        let spot = col(index, time: time, cols: cols)
        let drift = share(index, time: time + Art.look) - share(index, time: time - Art.look)
        guard abs(drift) >= Art.restShare else { return PixelGait(col: spot, move: .front) }
        let beats = time / Art.footBeat + Double(index) * Art.footPhase
        let isStep = beats.truncatingRemainder(dividingBy: 2).magnitude >= 1
        return PixelGait(col: spot, move: isStep ? .step : .stand, isLeft: drift < 0)
    }

    /// 會動的那一層平常多久重畫一次。走到哪、換哪隻腳只看時刻，所以計時中只是畫得少，
    /// 人還是在同一個地方；營火與精怪照時刻算第幾拍，重畫變勤也不會變快
    static func gap(isFocusing: Bool) -> Double {
        isFocusing ? Tokens.TribeArt.walkBeat : Art.redraw
    }

    /// 鈴響了等你收下：位置照平常走，一輪裡先舉手跳一下、再放下來，每個人各跳各的
    static func cheer(_ index: Int, time: Double, cols: Int) -> PixelGait {
        guard time.isFinite else { return PixelGait(col: 0, move: .front) }
        let part = fraction(time * Art.cheerRate + Double(index) * Art.footPhase)
        let isUp = part > Art.cheerHopFrom && part < Art.cheerHopInto
        return PixelGait(
            col: col(index, time: time, cols: cols),
            move: part < Art.cheerRaise ? .raise : .front,
            lift: isUp ? 1 : 0
        )
    }

    /// 編號打散成 0 到 1：同一個編號永遠是同一個數，相鄰的編號離得遠
    static func scatter(_ seed: Int) -> Double {
        fraction(Double(seed) * Art.scatter)
    }

    static func fraction(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        return value - value.rounded(.down)
    }
}
