import SwiftUI

private typealias Show = Tokens.TreeShowArt

/// 祭典的畫面畫在哪（規格 5.4 那張表）。
enum PixelShowPlace: Equatable {
    case sky
    case whole
    case ground
    case house
    case folk
    case burst
}

/// 一小塊：左邊在第幾格、上緣在第幾格、幾格寬幾格高。
/// row 從哪裡算起看是哪一種畫面（地平線、最上面、底邊、那一排的腳），畫的時候才給。
struct PixelDab: Equatable {
    var col: Int
    var row: Int
    var wide = 1
    var tall = 1
    /// 那一種畫面自己的色表裡第幾個
    var ink = 0
}

/// 場景多大（格）：橫的幾格、天空與地面各幾格高。
struct PixelShowRoom: Equatable {
    var cols: Int
    var sky: Int
    var ground: Int

    var rows: Int {
        sky + ground
    }
}

/// 點過的祭典：哪幾種畫面開著。值是標籤編號，只有冒煙與發亮看。
struct PixelShows: Equatable {
    var list: [TreeShow: [String]] = [:]

    /// 有會動的：要一拍一拍重畫
    var isLively: Bool {
        list.keys.contains { PixelShow.isLively($0) }
    }

    func has(_ show: TreeShow) -> Bool {
        list[show] != nil
    }

    /// 這條線的房子冒不冒煙、發不發亮
    func covers(_ show: TreeShow, typeId: String) -> Bool {
        list[show]?.contains(typeId) ?? false
    }
}

/// 會冒煙或發亮的一棟：在第幾塊地、圖多寬多高。
struct PixelShowHouse: Equatable {
    var plot: Int
    var wide: Int
    var tall: Int
    var smokes: Bool
    var glows: Bool
    /// 發亮的那幾棟：沿著屋頂掛的燈、透光的門窗（PixelShowGlow.swift）
    var lights = PixelShowLights()
}

/// 天空有沒有字：整頁部落沒有；待機與休息、計時中的大時間排在天空裡（介面改版 DD2）。
enum PixelShowWords {
    case none
    case idle
    case focus
}

/// 會動的那一層這一格要的：哪幾種開著、第幾拍、哪幾棟冒煙發亮。
/// 預設是什麼都沒有：沒點過祭典的部落畫出來跟以前一模一樣。
struct PixelShowFrame: Equatable {
    var shows = PixelShows()
    var tick = Show.restTick
    /// 看不到、減少動態、計時中：只畫不動的那一格；雨、流星、花瓣、煙火不畫
    var still = true
    var houses: [PixelShowHouse] = []
    /// 這一次崇拜是大房子蓋好，而且點過煙火
    var booms = false
    /// 首頁的天空有字：鳥、風箏讓開大時間，多的雲不畫
    var words = PixelShowWords.none
    /// 大時間那一排的腳比地平線高幾格：極光照它讓開字與鈕；天空沒有字是 nil
    var skyFoot: Int?

    /// 會動的那一層多久重畫一次：有會動的祭典而且沒停著，至少照祭典的拍子
    func gap(_ usual: Double) -> Double {
        !still && shows.isLively ? min(usual, Show.beat) : usual
    }
}

/// 祭典的畫面每一拍畫在哪。跟 PixelFolk 一樣只看傳進來的拍數算，不讀時鐘、不用亂數、不存狀態。
/// 天上與整個畫面的在 PixelShowSky.swift，地上、房子、村民的在 PixelShowGround.swift。
enum PixelShow {
    static func place(_ show: TreeShow) -> PixelShowPlace {
        switch show {
        case .stars, .meteor, .aurora, .clouds, .birds, .kite, .rainbow: .sky
        case .rain, .petals: .whole
        case .flowers, .fireflies, .sparks, .flags, .lanterns, .bonfire: .ground
        case .smoke, .glow: .house
        case .cheer, .dance, .visitors, .runner: .folk
        case .fireworks: .burst
        }
    }

    /// 彩虹、小花不會動；外地人跟著村民的拍子走；煙火只在崇拜那幾秒，那時候本來就畫得快
    static func isLively(_ show: TreeShow) -> Bool {
        switch show {
        case .rainbow, .flowers, .visitors, .fireworks: false
        default: true
        }
    }

    /// 這一刻是第幾拍。停著的時候、壞掉的時刻都固定在 restTick
    static func tick(_ time: Double, still: Bool) -> Int {
        guard !still, time.isFinite else { return Show.restTick }
        let beats = (time / Show.beat).magnitude
        return TribeRule.whole(beats.truncatingRemainder(dividingBy: Show.tickLoop))
    }

    /// 一輪的前半段：一閃一閃、一上一下都看它
    static func isEarly(_ tick: Int, loop: Int) -> Bool {
        (tick % max(1, loop)) * 2 < loop
    }

    /// 超出 room 格就從另一頭繞回來；負的也繞得回來
    static func wrapped(_ value: Int, room: Int) -> Int {
        room > 0 ? (value % room + room) % room : 0
    }

    /// 第 index 個散在 room 格裡的第幾格：照編號算，每次都一樣
    static func strew(_ index: Int, step: Int, room: Int) -> Int {
        wrapped(index * step, room: room)
    }

    /// 色碼 → 這個外觀畫圖用的顏色，淡到 opacity
    static func tone(_ pair: TintPair, dark: Bool, opacity: Double = 1) -> Color {
        pair.rgb(dark: dark).color.opacity(opacity)
    }

    /// 哪幾棟要冒煙、發亮：蓋好的大房子，而且那條線點過。畫面上沒排到的不算
    static func houses(
        _ plots: [TribePlotState],
        shows: PixelShows,
        shown: Int,
        pitch: Int = Tokens.TribeArt.plotTall
    ) -> [PixelShowHouse] {
        guard shows.has(.smoke) || shows.has(.glow) else { return [] }
        return plots.indices.prefix(max(0, shown)).compactMap { index -> PixelShowHouse? in
            guard case let .done(built) = plots[index], built.tier > 0 else { return nil }
            let smokes = shows.covers(.smoke, typeId: built.typeId)
            let glows = shows.covers(.glow, typeId: built.typeId)
            guard smokes || glows else { return nil }
            let sprite = built.sprite
            return PixelShowHouse(
                plot: index,
                wide: sprite.width,
                tall: sprite.height,
                smokes: smokes,
                glows: glows,
                lights: glows ? lights(plots, at: index, pitch: pitch) : PixelShowLights()
            )
        }
    }
}

extension PixelFieldGrid {
    /// 祭典的畫面要的大小（格）
    var room: PixelShowRoom {
        PixelShowRoom(cols: cols, sky: horizonPx / unit, ground: (heightPx - horizonPx) / unit)
    }

    /// 這個 y（點）比地平線高幾格
    func rows(above y: CGFloat) -> Int {
        (horizonPx - PixelFieldLayout.pixels(y, scale: scale)) / unit
    }
}

extension PixelStage {
    /// 幾小塊塗同一個顏色。base 是 row 從第幾個螢幕像素算起。
    /// 合成一個形狀再塗：半透明的疊在一起才不會比較深
    func fill(
        _ dabs: [PixelDab],
        _ context: inout GraphicsContext,
        base: Int,
        tone: Color
    ) {
        guard !dabs.isEmpty else { return }
        var path = Path()
        for dab in dabs {
            path.addRect(grid.rect(
                x: dab.col * grid.unit,
                y: base + dab.row * grid.unit,
                cols: dab.wide,
                rows: dab.tall
            ))
        }
        context.fill(path, with: .color(tone))
    }

    /// 每一塊照自己的 ink 挑顏色；色表裡沒有的不畫
    func fill(
        _ dabs: [PixelDab],
        _ context: inout GraphicsContext,
        base: Int,
        tones: [Color]
    ) {
        for (index, tone) in tones.enumerated() {
            fill(dabs.filter { $0.ink == index }, &context, base: base, tone: tone)
        }
    }
}

extension PixelField {
    /// 祭典的畫面只畫不動的那一格：看不到、減少動態、進背景，或是計時中後面那一個（不讓人分心）
    var showStill: Bool {
        stopped || dawn != nil
    }

    /// 會動的那一層這一格要的（第幾拍等畫的時候才填）
    func showFrame(_ grid: PixelFieldGrid, rite: PixelRite?) -> PixelShowFrame {
        guard !shows.isEmpty else { return PixelShowFrame() }
        let list = PixelShows(list: shows)
        return PixelShowFrame(
            shows: list,
            tick: Show.restTick,
            still: showStill,
            // 正在疊的那一棟還沒蓋好，先不冒煙、不發亮
            houses: PixelShow
                .houses(plots, shows: list, shown: grid.shown, pitch: grid.pitch)
                .filter { $0.plot != build?.plot || build?.isRaised == true },
            booms: booms(rite)
        )
    }

    /// 這次崇拜要不要放煙火：點過煙火、是蓋好不是只送一部分、蓋好的是大房子
    private func booms(_ rite: PixelRite?) -> Bool {
        guard shows[.fireworks] != nil, let worship = rite?.worship, worship.full,
              let plot = worship.plot, plots.indices.contains(plot),
              case let .done(built) = plots[plot] else { return false }
        return built.tier > 0
    }
}
