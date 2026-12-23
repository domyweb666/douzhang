import SwiftUI

/// 一塊固定大小的畫面，把某一格擺在指定的地方時，要從哪一格開始畫、畫幾格、往左上挪多少。
struct LandFrame: Equatable {
    var top: LandSpot
    var columns: Int
    var rows: Int
    /// 畫布左上角相對畫面左上角：都是 0 或負的
    var offset: CGSize

    /// spot 的正中央擺在 center，畫布剛好蓋滿 size。
    init(spot: LandSpot, center: CGPoint, size: CGSize) {
        let cell = Tokens.Land.cell
        // 對到整數點：一格圖對到整數個螢幕像素，圖才不會糊
        let left = (center.x - cell / 2).rounded(.down)
        let above = (center.y - cell / 2).rounded(.down)
        let west = max(0, TribeRule.whole(Double((left / cell).rounded(.up))))
        let north = max(0, TribeRule.whole(Double((above / cell).rounded(.up))))
        top = LandSpot(x: spot.x - west, y: spot.y - north)
        offset = CGSize(
            width: left - CGFloat(west) * cell,
            height: above - CGFloat(north) * cell
        )
        columns = max(1, TribeRule.whole(Double(((size.width - offset.width) / cell).rounded(.up))))
        rows = max(1, TribeRule.whole(Double(((size.height - offset.height) / cell).rounded(.up))))
    }

    /// 畫面上這一點是哪一格。
    func spot(at point: CGPoint) -> LandSpot {
        LandFrame.spot(
            at: CGPoint(x: point.x - offset.width, y: point.y - offset.height),
            top: top
        )
    }

    /// 畫布上這一點是哪一格。
    static func spot(at point: CGPoint, top: LandSpot) -> LandSpot {
        let cell = Tokens.Land.cell
        let east = TribeRule.whole(Double(point.x / cell))
        let south = TribeRule.whole(Double(point.y / cell))
        return LandSpot(x: top.x + east, y: top.y + south)
    }

    /// 整張：產生好的地圖外面再多畫 rim 格過不去的雲。
    static func whole(_ map: LandMap, rim: Int = Tokens.LandPage.rim) -> LandWindow {
        let xs = map.tiles.keys.map(\.x)
        let south = map.tiles.keys.map(\.y)
        let west = (xs.min() ?? 0) - rim
        let north = (south.min() ?? 0) - rim
        return LandWindow(
            top: LandSpot(x: west, y: north),
            columns: (xs.max() ?? 0) + rim - west + 1,
            rows: (south.max() ?? 0) + rim - north + 1
        )
    }

    /// 雲要多畫幾格：平常 rim 格，手機比整張地圖還高的就補到蓋滿，下面才不會空一條。
    static func rim(_ map: LandMap, filling size: CGSize) -> Int {
        let bare = whole(map, rim: 0)
        let wide = size.width / Tokens.Land.cell - CGFloat(bare.columns)
        let tall = size.height / Tokens.Land.cell - CGFloat(bare.rows)
        let short = (max(wide, tall) / 2).rounded(.up)
        return max(Tokens.LandPage.rim, TribeRule.whole(Double(short)))
    }
}

/// 畫面最上面的一層底色，往下淡掉：地圖鋪到狀態列後面，時間與電量才看得清楚。
struct LandTopFade: View {
    var body: some View {
        LinearGradient(
            colors: [Tokens.Colors.background, Tokens.Colors.background.opacity(0)],
            startPoint: .top,
            endPoint: .bottom
        )
        .frame(height: Tokens.LandPage.topFade)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 讀屏聽到的地圖，給 accessibilityChildren 用：霧裡走得到的、看得到動靜的一格一項，點兩下設成目標；
/// 走過的先收成一項，點兩下才攤開。每一項平分地圖的高，不會跑到隔壁那頁去。
struct LandSpoken: View {
    var shot: TripSnapshot
    var isOpen: Bool
    var onTap: (LandSpot) -> Void
    var onWalked: () -> Void

    var body: some View {
        VStack(spacing: .zero) {
            ForEach(LandSpoken.lit(shot), id: \.self) { spot in
                if let guest = shot.news[spot] {
                    aimItem(WordsLand.litSpoken(spot, guest: guest), spot: spot)
                }
            }
            ForEach(LandSpoken.fog(shot), id: \.self) { spot in
                aimItem(LandSpoken.text(spot, in: shot), spot: spot)
            }
            ForEach(LandSpoken.camps(shot), id: \.self) { spot in
                item(WordsLand.campSpoken(spot, level: shot.camps[spot] ?? 0)) { onTap(spot) }
                    .accessibilityHint(WordsLand.campHint)
            }
            if !shot.open.isEmpty {
                item(WordsLand.walked(shot.open.count), action: onWalked)
                    .accessibilityHint(WordsLand.walkedHint(isOpen: isOpen))
            }
            if isOpen {
                ForEach(LandSpoken.walked(shot), id: \.spot) { stop in
                    Rectangle().accessibilityLabel(WordsLand.walkedSpoken(stop))
                }
            }
        }
    }

    private func aimItem(_ text: String, spot: LandSpot) -> some View {
        let isAimed = shot.target == spot
        return item(text) { onTap(spot) }
            .accessibilityValue(isAimed ? WordsLand.aimed : "")
            .accessibilityHint(isAimed ? WordsLand.unaimHint : WordsLand.aimHint)
    }

    private func item(_ text: String, action: @escaping () -> Void) -> some View {
        Rectangle()
            .accessibilityLabel(text)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
    }

    /// 走得到的邊緣，加上遠一點但看得到動靜的。離上次停的地方近的先念。
    static func fog(_ shot: TripSnapshot) -> [LandSpot] {
        sorted(shot.edge.union(shot.signs.keys), shot)
    }

    /// 亮著的格子：客人說那裡有東西。
    static func lit(_ shot: TripSnapshot) -> [LandSpot] {
        sorted(Set(shot.news.keys), shot)
    }

    /// 外面還能改建的據點。家從左上的「部落」進。
    static func camps(_ shot: TripSnapshot) -> [LandSpot] {
        let open = shot.camps.filter { spot, level in
            spot != .home && CampRule.cost(level: level + 1, crafts: shot.crafts) != nil
        }
        return sorted(Set(open.keys), shot)
    }

    private static func sorted(_ spots: Set<LandSpot>, _ shot: TripSnapshot) -> [LandSpot] {
        spots.sorted { one, two in
            let near = one.gap(shot.stand)
            let far = two.gap(shot.stand)
            return near == far ? (one.y, one.x) < (two.y, two.x) : near < far
        }
    }

    /// 地形只有邊緣那一圈看得出來，更裡面的只講動靜，跟眼睛看到的一樣。
    static func text(_ spot: LandSpot, in shot: TripSnapshot) -> String {
        let bio = shot.edge.contains(spot) ? shot.map.tiles[spot]?.bio : nil
        return WordsLand.fog(
            spot,
            bio: bio,
            sign: shot.signs[spot],
            match: shot.matches[spot]
        )
    }

    /// 走過的，新的先念。
    static func walked(_ shot: TripSnapshot) -> [LandStop] {
        shot.open.values.sorted { one, two in
            one.trip == two.trip
                ? (one.spot.y, one.spot.x) < (two.spot.y, two.spot.x) : one.trip > two.trip
        }
    }
}
