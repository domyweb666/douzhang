import SwiftUI

/// 半頁開著的那一塊地。sheet(item:) 要一個有 id 的東西；用 item 開，收起來時內容還是那一塊。
struct TribePick: Identifiable {
    var id: Int
}

/// 點一塊地開的半頁。presents 是 false 就不開也不動 desk.picked（半頁只有一份，不能兩個地方各開各的）。
/// 半頁收好了才開樹頁（「看樹」「去樹上看」）。
struct TribePlotHost: ViewModifier {
    var desk: TribeDesk
    var presents: Bool

    func body(content: Content) -> some View {
        content.sheet(item: pick, onDismiss: { desk.sheetClosed() }, content: { item in
            TribePlotSheet(plot: item.id).environment(desk)
        })
    }

    private var pick: Binding<TribePick?> {
        Binding(
            get: { presents ? desk.picked.map { TribePick(id: $0) } : nil },
            set: { next in
                if next == nil, presents {
                    desk.picked = nil
                }
            }
        )
    }
}

/// 部落的場景加上點地的半頁：待機後面、整頁部落、計時中的背景用的是同一個。
/// 給多大畫多大，自己不管安全區；地面從 horizonY 開始（這個 View 自己的座標）。
/// 點地、動工、送物資都交給 TribeDesk，這裡只把它算好的東西交給像素圖（PixelField）。
/// 房子疊完的那一下輕震一次，一個動作最多這一次；收下那一下的震照舊由 RootView 發。
/// 最上面那句話不在這裡畫：這一層鋪到安全區外面，那句話由 HomeTribe 與 TribeScreen 疊在安全區裡。
/// 點到還在出沒的精怪也交給 TribeDesk（meet）；牠的說明半頁一樣由 HomeTribe 與 TribeScreen 掛。
/// 選地模式（從樹回來要蓋一棟、要搬一棟）：空地的「＋」變金色，點空地直接動工或搬過去，不開半頁。
/// 新手要蓋第一樣時「＋」也是金色，點了照平常開半頁。
/// 首頁四態共用一個（HomeTribeScene）。計時中與鈴響是 locked：只看不能點，天色照 dawn 走。
struct TribeYard: View {
    var horizonY: CGFloat
    /// 這一頁現在看不到（滑到別頁、被整頁部落或樹頁蓋住）：停掉走動
    var paused: Bool
    /// 整頁部落蓋在上面時，底下那一個是 false：半頁只有一份（TribeDesk.picked），
    /// 兩個場景同時活著不能各開各的、也不能各震各的
    var presents = true
    /// 計時中的進度 0...1：太陽升到幾成、天色亮到幾成。nil＝平常
    var dawn: Double?
    /// 計時中後面那一個是 true：不收點擊、不開半頁、不震、不拜
    var locked = false
    /// 計時中太陽走的弧線（介面改版 DD2）；nil＝不畫，太陽照平常的位置
    var arc: PixelSunArc?
    /// 首頁待機與休息：太陽與雲放在大時間那一排的左右兩邊（HomeSkyline.clockFoot）
    var clockFoot: CGFloat?
    /// 首頁四態大時間那一排的腳：極光照它讓開字；整頁部落沒有字，不給
    var skyFoot: CGFloat?
    /// 首頁那個村民正在講話（泡泡在 HomeTribeScene）：照這個姿勢站在營火左邊不走動
    var talk: PixelPose?
    /// 地塊的半頁由外面掛（首頁的在 HomeTribe）：休息到點換成待機時，開著的半頁不能跟著關掉再開
    var sheetOutside = false
    /// 正在演的收下祭拜；整頁部落不演，不給
    var kneel: PixelKneelPlay?
    /// 天空正在演的那一段（HomeTurn、HomeSunup）、村民停下來看日出；整頁部落沒有
    var sky: PixelSkyPlay?
    var watch: PixelWatchPlan?
    /// 正在演的換時代（收下那一刻就有）；整頁部落不演，不給
    var epoch: PixelEraPlay?
    @Environment(TribeDesk.self) private var desk
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?

    /// 這一個場景開不開半頁、收不收點擊、震不震
    private var active: Bool {
        presents && !locked
    }

    var body: some View {
        ZStack {
            if let shot = desk.snapshot {
                field(shot)
            }
        }
        .modifier(TribePlotHost(desk: desk, presents: active && !sheetOutside))
        .haptic(.impact(weight: .light), trigger: desk.finished) { _ in active }
        .modifier(TribeRiteFeel(desk: desk, presents: presents))
        .modifier(TribeRaiseFeel(desk: desk, active: active, paused: paused))
        .allowsHitTesting(!locked)
    }

    /// 還在出沒的精怪（在地上走、點得到）與學會的儀式（站在地平線兩邊）分開給。
    /// 像素圖新加的欄位都有預設值，建好再一個一個給：不管它們排在第幾個都對得上。
    private func field(_ shot: TribeSnapshot) -> some View {
        var scene = PixelField(
            era: shot.era,
            plots: shot.plots,
            folk: shot.folk,
            hasFire: shot.hasFire,
            spirits: shot.spirits.filter { !$0.learned && $0.count >= 1 }.map(\.kind),
            learned: shot.spirits.filter(\.learned).map(\.kind),
            horizonY: horizonY,
            picked: active ? desk.picked : nil,
            worship: desk.worship,
            paused: paused,
            label: { index in TribeYard.spoken(shot, index) },
            onTap: { index in touch(index) }
        )
        // 鎖著時不演，訊號照樣給：場景不重建，等一下解開鎖才看到的話，會把那一次當成新的再拜一遍
        // 正在跪拜、換時代時也不演小拜：人在營火旁邊，抽走再放回去會跳
        scene.skipsRites = locked || kneel != nil || epoch != nil
        scene.kneel = kneel
        scene.sky = sky
        scene.watch = watch
        scene.epoch = epoch
        scene.build = desk.raising.play
        scene.dawn = dawn
        scene.arc = arc
        scene.clockFoot = clockFoot
        scene.skyFoot = skyFoot
        scene.airHold = LaunchOptions.tribeAir
        scene.spiritLabel = { kind in WordsTribeUI.spiritSpoken(kind) }
        if active {
            scene.onSpirit = { kind in desk.meet(kind) }
        }
        scene.treeRows = shot.grove.landRows
        // 點過的祭典開的畫面；計時中後面那一個也畫，動不動由像素圖自己看 paused 與 dawn
        scene.shows = LaunchOptions.shows(shot.tree.shows)
        scene.planting = active && (desk.placing || desk.asksForPlot)
        scene.talk = talk
        // 只有首頁待機、休息、計時中的村民會講話；整頁部落的照平常走
        if talk == nil, clockFoot != nil || dawn != nil {
            scene.hushed = desk.hushed
        }
        return scene
    }

    /// 平常點地開半頁；選地模式點空地就在那裡蓋或搬過去。
    private func touch(_ index: Int) {
        guard desk.placing, let book else {
            desk.tap(index)
            return
        }
        let now = TimeText.nowMillis()
        desk.place(at: index, state: model.state, book: book, trips: trips, now: now)
    }

    /// 讀屏念那塊地的字。
    private static func spoken(_ shot: TribeSnapshot, _ index: Int) -> String {
        guard shot.plots.indices.contains(index) else { return "" }
        return WordsTribeUI.plotSpoken(shot.plots[index], index: index)
    }
}
