import Foundation

/// 湊出來的東西有什麼用。
enum MixEffect: Equatable, Sendable {
    /// 走兩格以上時多一格
    case wheel
    /// 到河邊順水多一格
    case boat
    /// 動靜看得遠一格，可以疊
    case sight
    /// 部落多一個人
    case folk
    /// 那種地形固定的發現，不管多遠都看得到動靜
    case reveal(TripPlace)
}

struct MixRecipe: Equatable, Sendable {
    var made: MixKind
    var first: TripItem
    var second: TripItem
    var effect: MixEffect?
}

/// 沒湊成時講哪一組句子。
enum MixFlop: Sendable {
    case alive, fire, blade, jar, any
}

/// 湊了一次的結果。
enum MixResult: Equatable, Sendable {
    /// useful 是 false：效果已經用不到了（那種地形都找完了），不寫效果
    case made(MixRecipe, useful: Bool)
    /// left 是還可以試幾次
    case missed(left: Int)
}

enum MixRule {}
