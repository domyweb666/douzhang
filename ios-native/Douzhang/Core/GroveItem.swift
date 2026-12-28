import Foundation

/// 一棵樹上的一樣：哪位神的第幾棟，0 是小東西。存檔的地塊 item 與 pin 寫的就是 text（"earth:2"），
/// 所以 TribeGod、TribeGoods 的 rawValue 從第 4 版（2026-12-28）起定了不能改。
struct GroveItem: Hashable, Sendable {
    var god: TribeGod
    var tier: Int

    private static let gap: Character = ":"

    var text: String {
        "\(god.rawValue)\(GroveItem.gap)\(tier)"
    }
}

extension GroveItem {
    /// 六位神、0...5，而且寫回去一字不差才算（"earth:02"、"earth:+2" 不收）。
    init?(_ text: String) {
        let parts = text.split(separator: GroveItem.gap, omittingEmptySubsequences: false)
        guard parts.count == 2, let god = TribeGod(rawValue: String(parts[0])),
              let tier = Int(parts[1]), String(tier) == parts[1],
              (0 ... TribeRule.tiers).contains(tier) else { return nil }
        self.init(god: god, tier: tier)
    }

    /// 地上這一塊算三十樣裡的哪一樣。小東西、自訂標籤的舊房子、寫壞的回 nil。
    /// 第 3 版以前的地塊沒有 item：t1 到 t5 對到那位神的第 tier 棟。
    init?(plot: TribePlot) {
        guard let text = plot.item else {
            guard let god = TribeRule.presetGods[plot.typeId],
                  (1 ... TribeRule.tiers).contains(plot.tier) else { return nil }
            self.init(god: god, tier: plot.tier)
            return
        }
        self.init(text)
        guard tier > 0 else { return nil }
    }
}

/// 要哪兩種物資、原價各幾份。讀檔擋壞值要用，所以放在這裡；價錢表只有這一份，
/// 規則那邊（GroveTable）從這裡拿，不要再抄一張。
extension GroveItem {
    /// 第 1 到第 5 棟：主的那種（這位神自己的）、副的那種各幾份
    static let mains = [60, 240, 600, 1080, 1500]
    static let sides = [40, 160, 400, 720, 1000]
    /// 副的那種是什麼，第 1 到第 5 棟
    static let pairs: [TribeGod: [TribeGoods]] = [
        .earth: [.clay, .wood, .wood, .stone, .hide],
        .forge: [.wood, .clay, .hide, .wood, .clay],
        .wisdom: [.stone, .hide, .clay, .hide, .wood],
        .stars: [.pigment, .stone, .pigment, .clay, .stone],
        .strength: [.grain, .grain, .grain, .pigment, .pigment],
        .nameless: [.hide, .pigment, .stone, .grain, .grain],
    ]

    /// 原價。小東西只要自己那一種。
    var base: [TribeGoods: Int] {
        let own = TribeRule.goods(god)
        let row = tier - 1
        guard GroveItem.mains.indices.contains(row), GroveItem.sides.indices.contains(row),
              let line = GroveItem.pairs[god], line.indices.contains(row)
        else {
            return [own: TribeRule.smallCost]
        }
        return [own: GroveItem.mains[row], line[row]: GroveItem.sides[row]]
    }
}

/// 地塊讀進來先過這一關。舊的照 TribeLand.clean，一個數字都不變；有 item 的在這裡修。
extension GroveItem {
    /// 三十樣裡同一樣出現兩次（不管新舊寫法）只留一塊，留哪一塊看 TribeLand.unique。
    /// marks 是每塊地最後一次動的時刻；沒有的照蓋好或動工那一刻。
    static func clean(
        _ plots: [Int: TribePlot],
        marks: [Int: Millis] = [:]
    ) -> [Int: TribePlot] {
        picked(plots.map { TribeLot(index: $0.key, plot: $0.value) }, marks: marks)
    }

    /// 同一塊地可以有好幾樣（幾台同一刻各說各的）：一起修、一起挑。
    static func picked(_ lots: [TribeLot], marks: [Int: Millis]) -> [Int: TribePlot] {
        let sound = lots.compactMap { lot -> TribeLot? in
            let plot = lot.plot.item == nil ? TribeLand.tidy(lot.plot) : tidy(lot.plot)
            return plot.map { TribeLot(index: lot.index, plot: $0) }
        }
        return TribeLand.unique(sound, marks: marks)
    }

    /// item 不認得、標籤編號不對：這一塊不收（nil）。一次付清才蓋得成，所以在地上就是蓋好的；
    /// 明細只留那一樣要的兩種、各夾在 0 到原價，付的重算成總和：寫壞了房子還在，少算的回到餘額。
    private static func tidy(_ raw: TribePlot) -> TribePlot? {
        guard let item = raw.item.flatMap({ GroveItem($0) }), !raw.typeId.isEmpty,
              !TribeLand.isCraft(raw.typeId) else { return nil }
        var parts: [String: Int] = [:]
        for (goods, price) in item.base {
            parts[goods.rawValue] = min(max(raw.parts?[goods.rawValue] ?? 0, 0), price)
        }
        var plot = raw
        plot.tier = item.tier
        plot.parts = parts
        plot.paid = parts.values.reduce(0, +)
        plot.cost = nil
        plot.doneAt = raw.doneAt ?? raw.startedAt
        return plot
    }
}
