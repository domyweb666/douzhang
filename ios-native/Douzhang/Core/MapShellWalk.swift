import Foundation

/// 地圖空殼上走來走去的人：在兩點中間來回，位置只看時鐘，一次走一個像素、不補間。
struct MapWalker: Equatable {
    /// 哪一種長相（0 到 3）
    let look: Int
    let owner: MapOwner
    let hasSpear: Bool
    /// 腳站的地方（像素）
    let from: MapSpot
    let goal: MapSpot
    /// 走一趟（單程）幾秒、起點錯開幾秒
    let lap: Double
    let delay: Double

    struct Pose: Equatable {
        var x: Int
        var foot: Int
        var isStep: Bool
    }

    func pose(at time: Double) -> Pose {
        let turns = (time + delay) / lap
        let part = turns.truncatingRemainder(dividingBy: 2)
        let share = part < 1 ? part : 2 - part
        let x = Double(from.x) + Double(goal.x - from.x) * share
        let foot = Double(from.y) + Double(goal.y - from.y) * share
        let beat = Int((time + delay) / MapWalker.beat)
        return Pose(x: Int(x.rounded()), foot: Int(foot.rounded()), isStep: beat % 2 == 1)
    }

    /// 換腳一次多久（秒）
    static let beat = 0.42

    /// 十二個村民在家裡；最滿的量再加紅、藍兩隊各十二個，從營地走到家旁邊
    static func crowd(_ load: MapLoad) -> [MapWalker] {
        let folk = (0 ..< 12).map(villager)
        let teams = load == .full ? MapCamp.allCases : [.red]
        return folk + teams.flatMap { camp in (0 ..< 12).map { soldier($0, of: camp) } }
    }

    private static func villager(_ index: Int) -> MapWalker {
        let row = MapShell.homeRow + index % MapShell.homeSide
        let left = MapShell.homeCol * MapShell.tileWide + index * 7
        let foot = (row + 1) * MapShell.tileTall + 2
        return MapWalker(
            look: index % 4,
            owner: .mine,
            hasSpear: index % 4 == 0,
            from: MapSpot(x: left, y: foot),
            goal: MapSpot(x: left + 38, y: foot),
            lap: 9 + Double(index),
            delay: Double(index) * 1.7
        )
    }

    /// 三個一排走
    private static func soldier(_ index: Int, of camp: MapCamp) -> MapWalker {
        let shift = MapSpot(x: index % 3 * 10, y: index / 3 * 8)
        let goal = MapSpot(x: 18, y: camp == .blue ? 11 : 18)
        func spot(_ tile: MapSpot) -> MapSpot {
            MapSpot(
                x: tile.x * MapShell.tileWide + shift.x,
                y: tile.y * MapShell.tileTall + shift.y
            )
        }
        return MapWalker(
            look: 0,
            owner: camp == .blue ? .blue : .red,
            hasSpear: true,
            from: spot(camp.tile),
            goal: spot(goal),
            lap: 24,
            delay: 0
        )
    }
}
