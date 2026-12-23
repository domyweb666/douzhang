import Foundation

/// 湊東西的字：那一塊的標題與按鈕、提示、效果、沒湊成的句子。
/// 二十八樣的名字與句子在 WordsMixLines.swift，都從原型轉出來。
enum WordsMix {
    static let title = "拿兩樣湊湊看"
    static let anyClue = "今天沒有人有主意，隨便湊也可以。"
    static let slot = "挑一樣"
    static let plus = "＋"
    static let leave = "不湊了"
    static let mix = "湊在一起"
    static let again = "還可以再試一次。"
    static let enough = "今天先這樣"
    static let keep = "放進部落"
    static let more = "再湊一樣"
    static let start = "湊湊看"
    static let tried = "湊過了"
    static let spent = "用完了"

    static func name(_ kind: MixKind) -> String {
        entries[kind]?.name ?? ""
    }

    static func line(_ kind: MixKind) -> String {
        entries[kind]?.line ?? ""
    }

    static func hint(_ kind: MixKind) -> String {
        entries[kind]?.hint ?? ""
    }

    /// 最上面那句：現在湊得成的講提示，沒有就說隨便湊也可以。
    static func clue(_ recipe: MixRecipe?) -> String {
        recipe.map { "村民說：「\(hint($0.made))」" } ?? anyClue
    }

    static func made(_ kind: MixKind) -> String {
        "湊出來了：\(name(kind))"
    }

    static func effect(_ effect: MixEffect) -> String {
        switch effect {
        case .wheel: "一趟走兩格以上的時候，多走一格"
        case .boat: "走到河邊，會順著水多走一格"
        case .sight: "霧裡的動靜，再遠一格也看得到"
        case .folk: "部落多了一個人"
        case let .reveal(place): reveal(place)
        }
    }

    static func reveal(_ place: TripPlace) -> String {
        "\(WordsTrip.placeName(place))的動靜，再遠都看得到"
    }

    /// 沒湊成的句子。先後照編號排過，同一對不管先挑哪樣都講同一句。
    static func flop(_ one: TripItem, _ two: TripItem) -> String {
        let pair = [one, two].sorted { $0.id < $1.id }
        let pick = MixRule.flop(pair[0], pair[1])
        let lines = flops[pick.kind] ?? []
        guard !lines.isEmpty else { return "" }
        let other = pair.first { $0 != tool(pick.kind) } ?? pair[1]
        return lines[abs(pick.turn % lines.count)]
            .replacingOccurrences(of: "{a}", with: WordsTrip.name(pair[0]))
            .replacingOccurrences(of: "{b}", with: WordsTrip.name(pair[1]))
            .replacingOccurrences(of: "{o}", with: WordsTrip.name(other))
    }

    /// 這一組句子講的是哪一樣工具；{o} 是另外那一樣。
    private static func tool(_ kind: MixFlop) -> TripItem? {
        switch kind {
        case .fire: .fire
        case .blade: .keep(.blade)
        case .jar: .keep(.jar)
        case .alive, .any: nil
        }
    }

    static func already(_ kind: MixKind) -> String {
        "這兩樣湊過了，湊出來的是\(name(kind))。"
    }

    static func picked(_ item: TripItem) -> String {
        "拿掉\(WordsTrip.name(item))"
    }
}
