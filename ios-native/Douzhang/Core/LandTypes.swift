import Foundation

/// 地圖上的一格。家是 (0,0)，x 往東、y 往南。
struct LandSpot: Hashable, Sendable {
    static let home = LandSpot(x: 0, y: 0)

    var x: Int
    var y: Int
}

extension LandSpot {
    /// 存檔與雲端的寫法："-3,4"
    var text: String {
        "\(x),\(y)"
    }

    /// 只收平常的寫法："01,2"、"+1,2" 不收，兩台存出來的字才會一樣。
    init?(_ text: String) {
        let parts = text.split(separator: ",", omittingEmptySubsequences: false)
        guard parts.count == 2, let east = Int(parts[0]), let south = Int(parts[1]) else {
            return nil
        }
        self.init(x: east, y: south)
        guard self.text == text else { return nil }
    }

    /// 走幾格到得了（只能上下左右走）
    func gap(_ other: LandSpot) -> Int {
        abs(x - other.x) + abs(y - other.y)
    }

    /// 上、右、下、左。順序跟原型一樣，產生地圖靠它
    var around: [LandSpot] {
        [
            LandSpot(x: x, y: y - 1),
            LandSpot(x: x + 1, y: y),
            LandSpot(x: x, y: y + 1),
            LandSpot(x: x - 1, y: y),
        ]
    }
}

/// 地形。
enum LandBio: String, CaseIterable, Sendable {
    case meadow, river, forest, mountain

    /// 草地上沒有自己的發現
    var place: TripPlace? {
        TripPlace(rawValue: rawValue)
    }
}

/// 霧裡看得到的動靜。
enum LandSign: Sendable {
    case smoke, glow, sound, shadow
}

/// 一格上面有什麼。
enum LandKind: Equatable, Sendable {
    case home
    /// 固定的發現
    case find(TripFind)
    /// 平地，走到就搭帳篷
    case base
    case track
    case sight
}

struct LandTile: Equatable, Sendable {
    var bio: LandBio
    var kind: LandKind
    /// 0...999，風景挑哪一句
    var roll: Int
}

/// 一張產生好的地圖。不在裡面的格子是還沒做的地區。
struct LandMap: Equatable, Sendable {
    var seed: UInt32
    var tiles: [LandSpot: LandTile]
}

/// 地圖的種子與產生的時刻。第一次出門才寫進出門紀錄。
struct LandSeed: Equatable, Sendable {
    var seed: UInt32
    var time: Millis
}

/// 腳印往哪邊：-1、0、1；near 是三格以內。
struct LandWay: Equatable, Sendable {
    var east: Int
    var south: Int
    var near: Bool
}

/// 走開的一格，與那時候遇到什麼。
struct LandStop: Equatable, Sendable {
    var spot: LandSpot
    var bio: LandBio
    /// 第幾趟（1 起）、收下的時刻、那顆的編號
    var trip: Int
    var time: Millis
    var key: String
    /// 帶回來的：固定的，或出發時抽的
    var find: TripFind?
    var isBase = false
    /// 腳印指的方向；不是腳印、都找完了是 nil
    var way: LandWay?
    var roll: Int
    /// 另一隊自己走開的；isThird 叫第三隊，不然是第二隊
    var isTeam = false
    var isThird = false
    /// 去拿客人東西的那一站
    var guest: TripGuest?
}
