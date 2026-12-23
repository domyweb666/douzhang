import SwiftUI

/// 半頁開著的那一塊地。sheet(item:) 要一個有 id 的東西；用 item 開，收起來時內容還是那一塊。
struct TribePick: Identifiable {
    var id: Int
}

/// 部落的場景加上點地的半頁：整頁部落、計時中的背景用的是同一個。
/// 給多大畫多大，自己不管安全區；地面從 horizonY 開始（這個 View 自己的座標）。
/// 點地、動工、送物資都交給 TribeDesk，這裡只把它算好的東西交給像素圖（PixelField）。
/// 蓋好的那一下輕震一次，一個動作最多這一次；收下番茄那一下的震照舊由 RootView 發。
/// 最上面那句話不在這裡畫：這一層鋪到安全區外面，那句話由 HomeTribe 與 TribeScreen 疊在安全區裡。
/// 點到還在出沒的精怪也交給 TribeDesk（meet）；牠的說明半頁一樣由 HomeTribe 與 TribeScreen 掛。
/// 點頭上有泡泡的村民，開的半頁由 TripPanelHost 掛（首頁一個、整頁部落一個）。
/// 計時中後面那一個（HomeTribeDawn）是 locked：只看不能點，天色照 dawn 走。
struct TribeYard: View {
    var horizonY: CGFloat
    /// 這一頁現在看不到（滑到別頁、被整頁部落蓋住）：停掉走動
    var paused: Bool
    /// 整頁部落蓋在上面時，底下那一個是 false：半頁只有一份（TribeDesk.picked），
    /// 兩個場景同時活著不能各開各的、也不能各震各的
    var presents = true
    /// 計時中的進度 0...1：太陽升到幾成、天色亮到幾成。nil＝平常
    var dawn: Double?
    /// 計時中後面那一個是 true：不收點擊、不開半頁、不震、不拜
    var locked = false
    /// 有值＝村民出門了：遠遠的人影走到哪。leavingAt 是按開始的那一刻，村民從那時走出畫面
    var trek: PixelTrek?
    var leavingAt: Date?
    @Environment(TribeDesk.self) private var desk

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
        .sheet(item: pick) { item in
            TribePlotSheet(plot: item.id).environment(desk)
        }
        .haptic(.impact(weight: .light), trigger: desk.finished) { _ in active }
        .allowsHitTesting(!locked)
    }

    private var pick: Binding<TribePick?> {
        Binding(
            get: { active ? desk.picked.map { TribePick(id: $0) } : nil },
            set: { next in
                if next == nil, active {
                    desk.picked = nil
                }
            }
        )
    }

    /// 還在出沒的精怪（在地上走、點得到）與學會的儀式（站在地平線兩邊）分開給。
    /// 像素圖新加的欄位都有預設值，建好再一個一個給：不管它們排在第幾個都對得上。
    private func field(_ shot: TribeSnapshot) -> some View {
        var scene = PixelField(
            era: shot.era,
            plots: shot.plots,
            folk: desk.trips.map { min(TribeRule.folkMax, $0.people) } ?? shot.folk,
            hasFire: shot.hasFire,
            spirits: shot.spirits.filter { !$0.learned && $0.count >= 1 }.map(\.kind),
            learned: shot.spirits.filter(\.learned).map(\.kind),
            horizonY: horizonY,
            picked: active ? desk.picked : nil,
            worship: locked ? nil : desk.worship,
            paused: paused,
            label: { index in TribeYard.spoken(shot, index) },
            onTap: { index in desk.tap(index) }
        )
        scene.dawn = dawn
        scene.spiritLabel = { kind in WordsTribeUI.spiritSpoken(kind) }
        if active {
            scene.onSpirit = { kind in desk.meet(kind) }
        }
        addTrip(to: &scene)
        return scene
    }

    /// 出門的那幾樣：有話要問的村民、計時中的人影。
    private func addTrip(to scene: inout PixelField) {
        scene.trek = trek
        scene.leavingAt = leavingAt
        addGuests(to: &scene)
        guard active, let ask = desk.trips?.ask else { return }
        scene.asking = true
        scene.askLabel = WordsTrip.askSpoken
        scene.onAsk = { desk.trip.panel = .ask(ask) }
    }

    /// 等著招待的客人與他們留下的東西。計時中也看得到，只是點不到。
    private func addGuests(to scene: inout PixelField) {
        guard let shot = desk.trips else { return }
        let waiting = shot.guests
        scene.guests = waiting.map(\.who)
        scene.goodies = shot.goodies.map(\.who)
        guard active else { return }
        if !shot.goodies.isEmpty {
            scene.goodyLabel = WordsGuest.shelf(shot.goodies)
        }
        scene.guestLabel = { who in
            waiting.first { $0.who == who }.map { WordsGuest.spoken($0) } ?? ""
        }
        scene.onGuest = { desk.trip.panel = .spend(nil) }
    }

    /// 讀屏念那塊地的字。
    private static func spoken(_ shot: TribeSnapshot, _ index: Int) -> String {
        guard shot.plots.indices.contains(index) else { return "" }
        return WordsTribeUI.plotSpoken(shot.plots[index], index: index)
    }
}
