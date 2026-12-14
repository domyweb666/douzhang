import Foundation

/// 標籤畫在畫面上的顏色：存檔的番茄色＋第幾階。番茄只有五色（TomatoTone），六個以上的標籤一定撞色，
/// 多米 12-13 選「同色分深淺」：同一色的第 1 個標籤用原色、第 2 個淺一階、第 3 個深一階，第 4 個起輪回。
/// 只在畫面上算，存檔的 TagType.color 不改、資料格式不改。色怎麼調在 Design/TagShades.swift。
struct TagTint: Hashable {
    var color: TomatoColor
    /// 0 原色、1 淺一階、2 深一階
    var step = 0

    /// 幾階輪一次
    static let steps = 3

    /// 這個標籤在同一色裡排第幾（照 list 的順序，從 0 數），輪回成階。不在清單裡的算原色。
    static func step(of typeId: String, in list: [TagType]) -> Int {
        guard let index = list.firstIndex(where: { $0.id == typeId }) else { return 0 }
        let tone = list[index].color.tone
        let before = list[..<index].filter { $0.color.tone == tone }.count
        return before % steps
    }
}

extension AppState {
    /// 排階用的順序：現有標籤照設定裡的順序，刪掉的接在後面（跟分析長條疊的順序一樣），
    /// 舊番茄的刪掉標籤才不會跟現有的同色同階。
    private var tintOrder: [TagType] {
        settings.types + settings.removedTypes.map(\.type)
    }

    /// 這個標籤畫成什麼色。改順序、刪標籤、改顏色都從這裡重算，不用另外記。
    func tint(of type: TagType) -> TagTint {
        TagTint(color: type.color, step: TagTint.step(of: type.id, in: tintOrder))
    }

    /// 只有標籤編號時（番茄、作廢、計時中那顆）
    func tint(typeId: String) -> TagTint {
        tint(of: Machine.typeOf(self, typeId))
    }
}
