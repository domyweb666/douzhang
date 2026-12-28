import SwiftUI

/// 六種物資自己的顏色（LL 規格代決 12）：標籤色只留在房子上，物資條、進度條、倉庫的色塊用這一組。
/// 色塊與進度條外面一定有一圈線（Tokens.Pixel.line），旁邊一定寫名字，不單靠顏色分。
///
/// 對比表（色塊看它旁邊的東西；TokensGroveTests 照這張查，都要 3 以上）：
///
/// | 物資 | 淺色 | 對線 | 深色 | 對紙的亮階 |
/// |---|---|---|---|---|
/// | 穀子 | FFC72E | 9.8 | FFCF4A | 8.7 |
/// | 石頭 | 8E9DAC | 5.5 | A9B8C6 | 6.3 |
/// | 顏料 | A98BE0 | 5.4 | B99CF0 | 5.5 |
/// | 木頭 | 9A6A3E | 3.3 | B07B4A | 3.5 |
/// | 獸皮 | F2C9A0 | 9.9 | F0D0AC | 8.7 |
/// | 陶土 | E8542E | 4.2 | F26B47 | 4.2 |
///
/// 淺色外觀的穀子、獸皮跟紙很接近，所以進度條裝到哪裡要再畫一條線（GroveBar），不能只靠兩塊顏色分。
extension Tokens {
    enum Goods {
        static func tint(_ goods: TribeGoods) -> TintPair {
            switch goods {
            case .grain: grain
            case .stone: stone
            case .pigment: pigment
            case .wood: wood
            case .hide: hide
            case .clay: clay
            }
        }

        /// 跟著深淺模式換的顏色（先建好的，捲動時不現建）
        static func fill(_ goods: TribeGoods) -> Color {
            fills[goods] ?? Pixel.line
        }

        private static let grain = TintPair(0xFFC72E, 0xFFCF4A)
        private static let stone = TintPair(0x8E9DAC, 0xA9B8C6)
        private static let pigment = TintPair(0xA98BE0, 0xB99CF0)
        private static let wood = TintPair(0x9A6A3E, 0xB07B4A)
        private static let hide = TintPair(0xF2C9A0, 0xF0D0AC)
        private static let clay = TintPair(0xE8542E, 0xF26B47)

        private static let fills: [TribeGoods: Color] = Dictionary(
            uniqueKeysWithValues: TribeGoods.allCases.map { ($0, tint($0).color) }
        )
    }
}
