import Accessibility
import SwiftUI

/// 休息畫面的湊東西。內容跟「東西」那頁湊的是同一份。
struct MixCard: View {
    var shot: TripSnapshot
    var onDone: () -> Void

    var body: some View {
        MixBoard(shot: shot, onDone: onDone).modifier(TribeCardLook())
    }
}

/// 湊東西：提示、兩個空格、東西清單、「不湊了」「湊在一起」。一趟兩次，湊成一次就收工。
/// 沒成的把那句話放在提示的位置，還有一次就留在這裡，沒有了就換成「今天先這樣」。
struct MixBoard: View {
    /// 湊完之後換成的那一張
    private enum Ending: Equatable {
        case made(MixRecipe, useful: Bool)
        case enough(String)
    }

    var shot: TripSnapshot
    var onDone: () -> Void
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var picks: [TripItem] = []
    /// 剛剛沒湊成的那句，挑了別的就收掉
    @State private var note: String?
    @State private var ending: Ending?
    @State private var shakes: CGFloat = 0
    @State private var cheers = 0

    var body: some View {
        VStack(spacing: Tokens.Layout.group) {
            switch ending {
            case let .made(recipe, useful)?:
                MixMade(recipe: recipe, useful: useful, craft: craft(recipe))
                TripPillRow {
                    // 有鼓樓的，同一次休息可以再湊一樣
                    if (trips?.triesLeft(shot) ?? 0) > 0 {
                        TripPill(label: WordsMix.more) { ending = nil }
                    }
                    TripPill(label: WordsMix.keep, strong: true, action: onDone)
                }
            case let .enough(line)?:
                heading(WordsMix.enough, line: line)
                TripPill(label: WordsTrip.fine, strong: true, action: onDone)
            case nil:
                board
                buttons
            }
        }
        .haptic(.selection, trigger: picks)
        .haptic(.impact(weight: .light), trigger: cheers)
        .task { await openForShot() }
    }

    // MARK: 挑

    /// 平常只有清單捲；字放很大時整塊捲，不然清單沒有位子。
    @ViewBuilder private var board: some View {
        if typeSize.isAccessibilitySize {
            ScrollView {
                VStack(spacing: Tokens.Layout.group) {
                    top
                    bag
                }
                .background(PromptTouches())
            }
            .scrollBounceBehavior(.basedOnSize)
        } else {
            top
            ScrollView {
                bag.background(PromptTouches())
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private var top: some View {
        VStack(spacing: Tokens.Layout.group) {
            heading(WordsMix.title, line: note ?? WordsMix.clue(MixRule.hint(shot)))
            HStack(spacing: Tokens.Layout.item) {
                slot(0)
                Text(WordsMix.plus)
                    .font(Tokens.Fonts.bodyStrong)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .accessibilityHidden(true)
                slot(1)
            }
            .modifier(MixShake(shakes: reduceMotion ? 0 : shakes))
        }
    }

    private func heading(_ title: String, line: String) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
            Text(title)
                .font(Tokens.Fonts.bodyStrong)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(line)
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Colors.textPrimary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func slot(_ index: Int) -> some View {
        let item = picks.indices.contains(index) ? picks[index] : nil
        return MixSlot(item: item) {
            if picks.indices.contains(index) {
                picks.remove(at: index)
            }
        }
    }

    private var bag: some View {
        let made = Set(shot.made.keys)
        return ThingGrid {
            ForEach(MixBoard.order(shot)) { item in
                ThingCell(
                    item: item,
                    selected: picks.contains(item),
                    faded: MixRule.isSpent(item, made: made) || isUsedUp(item),
                    note: spokenNote(item, made: made)
                ) {
                    pick(item)
                }
            }
        }
    }

    /// 剛到手的在前，用完的在後，其他新的在前。
    static func order(_ shot: TripSnapshot) -> [TripItem] {
        let made = Set(shot.made.keys)
        let items = Array(shot.items.reversed())
        let left = items.filter { !MixRule.isSpent($0, made: made) }
        let spent = items.filter { MixRule.isSpent($0, made: made) }
        return left.filter { shot.fresh.contains($0) }
            + left.filter { !shot.fresh.contains($0) }
            + spent
    }

    /// 已經挑了一樣：跟它湊過沒成的、湊成過的都變淡。變淡一樣挑得到。
    private func isUsedUp(_ item: TripItem) -> Bool {
        guard picks.count == 1, let first = picks.first, first != item else { return false }
        return trips?.isTried(first, item) == true || madeBefore(first, item) != nil
    }

    private func spokenNote(_ item: TripItem, made: Set<MixKind>) -> String {
        if MixRule.isSpent(item, made: made) {
            return WordsMix.spent
        }
        return isUsedUp(item) ? WordsMix.tried : ""
    }

    private func madeBefore(_ one: TripItem, _ two: TripItem) -> MixKind? {
        guard let kind = MixRule.recipe(one, two)?.made, shot.made[kind] != nil else { return nil }
        return kind
    }

    /// 兩格都滿了再點別的：換掉第二格。
    private func pick(_ item: TripItem) {
        note = nil
        if let index = picks.firstIndex(of: item) {
            picks.remove(at: index)
        } else if picks.count < 2 {
            picks.append(item)
        } else {
            picks[1] = item
        }
    }

    // MARK: 湊

    private var buttons: some View {
        TripPillRow {
            TripPill(label: WordsMix.leave, action: onDone)
            TripPill(label: WordsMix.mix, strong: true, disabled: picks.count < 2, action: mix)
        }
    }

    private func mix() {
        guard picks.count == 2, let trips else { return }
        let one = picks[0]
        let two = picks[1]
        let result = trips.mix(one, two, shot: shot, now: TimeText.nowMillis())
        picks = []
        switch result {
        case let .made(recipe, useful)?:
            ending = .made(recipe, useful: useful)
            cheers += 1
            let idea = craft(recipe).map { WordsSpend.idea($0) } ?? ""
            say("\(WordsMix.made(recipe.made))。\(WordsMix.line(recipe.made))\(idea)")
        case let .missed(left)?:
            missed(WordsMix.flop(one, two), left: left)
        case nil:
            // 湊成過的不算一次
            note = madeBefore(one, two).map { WordsMix.already($0) }
        }
    }

    /// 湊出這一樣才想得到、還沒蓋的建築。
    private func craft(_ recipe: MixRecipe) -> CraftKind? {
        CraftKind.allCases.first { $0.source == recipe.made && !shot.crafts.contains($0) }
    }

    private func missed(_ line: String, left: Int) {
        guard left > 0 else {
            ending = .enough(line)
            say(line)
            return
        }
        let text = line + WordsMix.again
        note = text
        say(text)
        withAnimation(Tokens.Motion.change) { shakes += 1 }
    }

    private func say(_ text: String) {
        AccessibilityNotification.Announcement(text).post()
    }

    /// 開發版截圖走查：照提示湊成一樣；或挑兩樣湊不成的，看沒湊成的樣子（會寫進走查用的存檔）。
    private func openForShot() async {
        let shown = LaunchOptions.tripShot
        guard shown == .restMade || shown == .restFlop else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs))
        if shown == .restMade, let recipe = MixRule.hint(shot) {
            picks = [recipe.first, recipe.second]
        } else {
            picks = MixBoard.misfit(shot)
        }
        mix()
    }

    private static func misfit(_ shot: TripSnapshot) -> [TripItem] {
        for one in shot.items {
            for two in shot.items where one != two && MixRule.recipe(one, two) == nil {
                return [one, two]
            }
        }
        return []
    }
}
