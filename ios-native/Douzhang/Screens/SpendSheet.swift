import SwiftUI

/// 「用物資」半頁：等著的客人、乾糧、據點。任何標籤的物資都收。
/// 花完就收起來，讓人看到全部的村民朝天空拜（TribeDesk.rejoice）。
struct SpendSheet: View {
    /// 從地圖點進來的那個據點排在最上面
    var first: LandSpot?
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(TribeDesk.self) private var desk

    private var total: Int {
        SpendSheet.total(desk.snapshot?.stocks ?? [])
    }

    var body: some View {
        SheetCard(title: WordsSpend.title) {
            VStack(alignment: .leading, spacing: Tokens.Layout.section) {
                note(WordsSpend.total(total))
                if let shot = desk.trips {
                    if first != nil {
                        camps(shot)
                    }
                    guests(shot)
                    food(shot)
                    if first == nil {
                        camps(shot)
                    }
                }
                if desk.snapshot?.craftOffers.isEmpty == false {
                    note(WordsSpend.plotHint)
                }
            }
        }
    }

    static func total(_ stocks: [TribeStock]) -> Int {
        stocks.reduce(0) { $0 + $1.balance }
    }

    /// 改成這一級會再多幾個人。CampRule.folk 是那個據點一共幾個
    static func folk(to level: Int) -> Int {
        CampRule.folk(level: level) - CampRule.folk(level: level - 1)
    }

    /// 還改得動的據點：指定的那個最前面，再來便宜的、離家近的。
    static func order(_ shot: TripSnapshot, first: LandSpot?) -> [LandSpot] {
        let open = shot.camps.filter { _, level in
            CampRule.cost(level: level + 1, crafts: shot.crafts) != nil
        }
        return open.keys.sorted { one, two in
            if (one == first) != (two == first) {
                return one == first
            }
            let left = (open[one] ?? 0, one.gap(.home))
            let right = (open[two] ?? 0, two.gap(.home))
            return left == right ? one.isBefore(two) : left < right
        }
    }

    // MARK: 三區

    @ViewBuilder
    private func guests(_ shot: TripSnapshot) -> some View {
        if !shot.guests.isEmpty {
            let cost = GuestRule.cost(hosted: shot.hosted, crafts: shot.crafts)
            section(WordsSpend.guestSection, line: WordsGuest.calm) {
                ForEach(shot.guests) { guest in
                    SpendRow(
                        sprite: SpendSheet.face(guest),
                        name: WordsGuest.host(guest),
                        line: WordsGuest.says(guest),
                        price: price(cost),
                        disabled: total < cost
                    ) {
                        host(guest)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func food(_ shot: TripSnapshot) -> some View {
        if shot.crafts.contains(.stall) {
            section(WordsSpend.food) {
                SpendRow(
                    sprite: PixelArt.craft(.stall),
                    name: shot.hasFood ? WordsSpend.food : WordsSpend.foodBuy,
                    line: shot.hasFood ? WordsSpend.foodHeld : WordsSpend.foodLine,
                    price: shot.hasFood ? nil : price(FoodRule.cost),
                    disabled: total < FoodRule.cost
                ) {
                    if buy(.food) != nil {
                        desk.rejoice(WordsSpend.foodReady)
                    }
                }
            }
        }
    }

    private func camps(_ shot: TripSnapshot) -> some View {
        let spots = SpendSheet.order(shot, first: first)
        let line = spots.isEmpty ? WordsSpend.campsDone : nil
        return section(WordsSpend.campSection, line: line) {
            ForEach(spots, id: \.self) { spot in
                camp(spot, shot)
            }
        }
    }

    private func camp(_ spot: LandSpot, _ shot: TripSnapshot) -> some View {
        let next = (shot.camps[spot] ?? 0) + 1
        let cost = CampRule.cost(level: next, crafts: shot.crafts) ?? 0
        let side = WordsSpend.campSide(spot, among: Array(shot.camps.keys))
        let folk = SpendSheet.folk(to: next)
        return SpendRow(
            sprite: PixelArt.camp(level: next),
            name: WordsSpend.raise(side, to: next),
            line: WordsSpend.campEffect(next) + WordsSpend.more(folk),
            price: price(cost),
            disabled: total < cost
        ) {
            if buy(.camp(spot)) != nil {
                desk.rejoice(WordsSpend.raised(side, to: next, folk: folk))
            }
        }
    }

    // MARK: 花

    private func host(_ guest: TripGuest) {
        if let spot = buy(.guest(guest.number))?.spot {
            desk.rejoice(WordsGuest.hosted(guest, spot: spot))
        } else if let shot = desk.trips, TripShop.place(guest, shot) == nil {
            // 地圖上沒有空的格子。其他買不成的是份數剛變了，半頁留著、那一列已經換成新的
            desk.trip.panel = nil
            desk.say(WordsGuest.noRoom, seconds: Tokens.TribePage.toastLong)
        }
    }

    private func buy(_ want: TripWant) -> TripBuy? {
        // 半頁正在收的那一下還點得到：連點兩下不能再花一次
        guard let book, let trips, desk.trip.panel != nil else { return nil }
        let now = TimeText.nowMillis()
        return desk.buy(want, state: model.state, book: book, trips: trips, now: now)
    }

    // MARK: 共用

    private func price(_ cost: Int) -> String {
        WordsSpend.price(cost, need: max(0, cost - total))
    }

    /// 客人的長相：跟部落裡站著的那一位同一張。
    private static func face(_ guest: TripGuest) -> PixelSprite {
        PixelArt.folk(guest.who, pose: .walk, looks: PixelArtFolk.looks.count)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Fonts.sub)
            .foregroundStyle(Tokens.Colors.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func section(
        _ title: String,
        line: String? = nil,
        @ViewBuilder rows: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            Text(title)
                .font(Tokens.Fonts.bodyStrong)
                .foregroundStyle(Tokens.Colors.textPrimary)
                .accessibilityAddTraits(.isHeader)
            if let line {
                note(line)
            }
            VStack(spacing: .zero) { rows() }
        }
    }
}
