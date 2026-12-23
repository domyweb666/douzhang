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
        let folk = CampRule.folk(level: next)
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
        } else {
            // 份數夠還買不成，只會是地圖上沒有空的格子
            desk.trip.panel = nil
            desk.say(WordsGuest.noRoom, seconds: Tokens.TribePage.toastLong)
        }
    }

    /// 扣掉、兩份一起重算、收半頁。買不成（畫面拿著舊的）只重算，回 nil。
    private func buy(_ want: TripWant) -> TripBuy? {
        guard let book, let trips, let shot = desk.trips,
              let stocks = desk.snapshot?.stocks else { return nil }
        let now = TimeText.nowMillis()
        let bought = trips.buy(want, shot: shot, stocks: stocks, now: now)
        desk.refresh(model.state, book: book, trips: trips, now: now)
        if bought != nil {
            desk.trip.panel = nil
        }
        return bought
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

    private func section<Rows: View>(
        _ title: String,
        line: String? = nil,
        @ViewBuilder rows: () -> Rows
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
