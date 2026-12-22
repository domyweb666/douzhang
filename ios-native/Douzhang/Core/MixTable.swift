import Foundation

/// 由 .vibe/update-feel-1220/Z-迷霧地圖/gen_swift.mjs 從原型轉出來，不手改。
/// 湊出來的東西。rawValue 寫進存檔與雲端，定了就不能改。
enum MixKind: String, CaseIterable, Sendable {
    case jam
    case chick
    case wheel
    case bone
    case boat
    case lantern
    case headband
    case guest
    case tablet
    case doorChild
    case drum
    case stumps
    case seat
    case well
    case market
    case bigChick
    case mural
    case fountain
    case field
    case carving
    case stable
    case sunstone
    case pen
    case armillary
    case knots
    case scriptorium
    case watchtower
    case basket
}

extension MixRule {
    /// 二十八個配方。順序就是村民給提示的先後
    static let all: [MixRecipe] = [
        MixRecipe(
            made: .jam,
            first: .find(TripFind(place: .river, number: 1)),
            second: .fire,
            effect: nil
        ),
        MixRecipe(
            made: .chick,
            first: .find(TripFind(place: .forest, number: 5)),
            second: .fire,
            effect: nil
        ),
        MixRecipe(
            made: .wheel,
            first: .find(TripFind(place: .mountain, number: 1)),
            second: .keep(.blade),
            effect: .wheel
        ),
        MixRecipe(
            made: .bone,
            first: .find(TripFind(place: .forest, number: 1)),
            second: .find(TripFind(place: .mountain, number: 1)),
            effect: nil
        ),
        MixRecipe(
            made: .boat,
            first: .find(TripFind(place: .river, number: 6)),
            second: .keep(.blade),
            effect: .boat
        ),
        MixRecipe(
            made: .lantern,
            first: .find(TripFind(place: .river, number: 2)),
            second: .keep(.jar),
            effect: .sight
        ),
        MixRecipe(
            made: .headband,
            first: .find(TripFind(place: .river, number: 7)),
            second: .keep(.blade),
            effect: nil
        ),
        MixRecipe(
            made: .guest,
            first: .find(TripFind(place: .forest, number: 2)),
            second: .fire,
            effect: .folk
        ),
        MixRecipe(
            made: .tablet,
            first: .find(TripFind(place: .forest, number: 2)),
            second: .find(TripFind(place: .forest, number: 1)),
            effect: .reveal(.forest)
        ),
        MixRecipe(
            made: .doorChild,
            first: .find(TripFind(place: .river, number: 3)),
            second: .find(TripFind(place: .forest, number: 7)),
            effect: .folk
        ),
        MixRecipe(
            made: .drum,
            first: .find(TripFind(place: .river, number: 3)),
            second: .find(TripFind(place: .mountain, number: 6)),
            effect: nil
        ),
        MixRecipe(
            made: .stumps,
            first: .find(TripFind(place: .river, number: 5)),
            second: .made(.drum),
            effect: nil
        ),
        MixRecipe(
            made: .seat,
            first: .find(TripFind(place: .river, number: 5)),
            second: .find(TripFind(place: .mountain, number: 8)),
            effect: nil
        ),
        MixRecipe(
            made: .well,
            first: .find(TripFind(place: .river, number: 8)),
            second: .find(TripFind(place: .river, number: 4)),
            effect: nil
        ),
        MixRecipe(
            made: .market,
            first: .find(TripFind(place: .forest, number: 4)),
            second: .find(TripFind(place: .river, number: 4)),
            effect: nil
        ),
        MixRecipe(
            made: .bigChick,
            first: .find(TripFind(place: .forest, number: 5)),
            second: .find(TripFind(place: .mountain, number: 5)),
            effect: .sight
        ),
        MixRecipe(
            made: .mural,
            first: .find(TripFind(place: .mountain, number: 2)),
            second: .find(TripFind(place: .mountain, number: 3)),
            effect: nil
        ),
        MixRecipe(
            made: .fountain,
            first: .find(TripFind(place: .mountain, number: 4)),
            second: .find(TripFind(place: .mountain, number: 8)),
            effect: nil
        ),
        MixRecipe(
            made: .field,
            first: .find(TripFind(place: .mountain, number: 7)),
            second: .fire,
            effect: nil
        ),
        MixRecipe(
            made: .carving,
            first: .find(TripFind(place: .forest, number: 3)),
            second: .keep(.blade),
            effect: nil
        ),
        MixRecipe(
            made: .stable,
            first: .find(TripFind(place: .forest, number: 3)),
            second: .find(TripFind(place: .forest, number: 8)),
            effect: .folk
        ),
        MixRecipe(
            made: .sunstone,
            first: .find(TripFind(place: .forest, number: 6)),
            second: .find(TripFind(place: .mountain, number: 6)),
            effect: nil
        ),
        MixRecipe(
            made: .pen,
            first: .find(TripFind(place: .mountain, number: 5)),
            second: .find(TripFind(place: .mountain, number: 3)),
            effect: nil
        ),
        MixRecipe(
            made: .armillary,
            first: .made(.wheel),
            second: .made(.sunstone),
            effect: .reveal(.mountain)
        ),
        MixRecipe(
            made: .knots,
            first: .made(.doorChild),
            second: .find(TripFind(place: .forest, number: 4)),
            effect: .reveal(.river)
        ),
        MixRecipe(
            made: .scriptorium,
            first: .made(.mural),
            second: .made(.knots),
            effect: nil
        ),
        MixRecipe(
            made: .watchtower,
            first: .made(.boat),
            second: .made(.lantern),
            effect: .sight
        ),
        MixRecipe(
            made: .basket,
            first: .made(.jam),
            second: .find(TripFind(place: .forest, number: 1)),
            effect: nil
        ),
    ]

    /// 會自己動的：兩樣都是的時候，沒湊成的句子換一組
    static let alive: Set<TripItem> = [
        .find(TripFind(place: .river, number: 5)),
        .find(TripFind(place: .river, number: 7)),
        .find(TripFind(place: .river, number: 8)),
        .find(TripFind(place: .river, number: 2)),
        .find(TripFind(place: .forest, number: 1)),
        .find(TripFind(place: .forest, number: 2)),
        .find(TripFind(place: .forest, number: 6)),
        .find(TripFind(place: .forest, number: 8)),
        .made(.chick),
        .made(.guest),
        .made(.doorChild),
        .made(.bigChick),
    ]
}
