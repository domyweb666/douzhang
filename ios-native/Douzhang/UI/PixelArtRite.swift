/// 收下時跑過來跪拜的側面圖，與落在地上的物資小包。圖本身在 PixelArtRiteFolk、
/// PixelArtRiteFolkMore、PixelArtRiteGoods（都是產生的），這裡是總表。
/// 全部朝右畫；朝左用左右翻過的那一份，先翻好放著，不在每一格重畫時翻。
enum PixelArtRite {
    /// 四種長相，照出現的先後，跟 PixelArtFolk.looks 對齊：村民、農夫、鐵匠、書生
    static let looks = [villager, farmer, smith, scholar]
    static let mirrored = looks.map(\.mirrored)

    /// 全部的圖（測試逐張查）
    static let all = looks.flatMap(\.all) + TribeGoods.allCases.compactMap { parcels[$0] }

    /// 第幾個村民、什麼動作、朝哪邊是哪張圖。正面的三種（站著看你、舉手、彎腰）不在這裡，回 nil，
    /// 用 PixelArt.folk。kinds 是這個時代有幾種長相。
    static func folk(
        _ index: Int,
        move: PixelMove,
        isLeft: Bool,
        kinds: Int
    ) -> PixelSprite? {
        let table = isLeft ? mirrored : looks
        let most = max(1, min(kinds, table.count))
        let seat = (index % most + most) % most
        return table.indices.contains(seat) ? table[seat].sprite(move) : nil
    }
}

/// 一種長相的八格：站、走、跑兩格、跪、舉手、俯身、額頭貼地。
struct PixelRiteLook: Equatable {
    let stand: PixelSprite
    let step: PixelSprite
    let runWide: PixelSprite
    let runNarrow: PixelSprite
    let kneel: PixelSprite
    let praise: PixelSprite
    let lean: PixelSprite
    let down: PixelSprite

    var all: [PixelSprite] {
        [stand, step, runWide, runNarrow, kneel, praise, lean, down]
    }

    var mirrored: PixelRiteLook {
        PixelRiteLook(
            stand: stand.mirrored,
            step: step.mirrored,
            runWide: runWide.mirrored,
            runNarrow: runNarrow.mirrored,
            kneel: kneel.mirrored,
            praise: praise.mirrored,
            lean: lean.mirrored,
            down: down.mirrored
        )
    }

    func sprite(_ move: PixelMove) -> PixelSprite? {
        switch move {
        case .front, .raise, .bow: nil
        case .stand: stand
        case .step: step
        case .runWide: runWide
        case .runNarrow: runNarrow
        case .kneel: kneel
        case .praise: praise
        case .lean: lean
        case .down: down
        }
    }
}

extension PixelSprite {
    /// 左右翻
    var mirrored: PixelSprite {
        PixelSprite(rows.map { String($0.reversed()) })
    }
}
