import SwiftUI

/// 首頁上跟出門有關的那一層：右上的東西與看整張、半頁與整張地圖掛在這裡，
/// 出門紀錄、選的那格變了就重算出門那一份。
/// 紀錄、標籤、地塊變了由 HomeTribe 一起算，這裡不重複。
struct HomeTrip: ViewModifier {
    var desk: TribeDesk
    /// 整頁部落蓋在上面：半頁由那一頁自己開
    var covered: Bool
    /// 開整頁部落：在地圖上點了還能改建的據點
    var onTribe: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(\.scenePhase) private var scenePhase

    private var showsPills: Bool {
        model.phase == .idle && book?.isOn == true
    }

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .topTrailing) {
                if showsPills {
                    HomeLandPills(desk: desk).padding(.top, Tokens.Space.m)
                }
            }
            .background { TripPanelHost(desk: desk, presents: !covered) }
            .background { wholeHost }
            // 花掉與搬回來的物資也在出門紀錄裡，部落那一份跟著算；剛算過的不再算一次
            .onChange(of: trips?.sheet) { _, _ in refreshBoth() }
            .onChange(of: trips?.target) { _, _ in refresh() }
            // 提問要隔天才問：放著過夜再打開，換了一天就重算
            .onChange(of: scenePhase) { _, next in
                if next == .active, desk.trip.isStale(now: TimeText.nowMillis()) {
                    refresh()
                }
            }
            // 整頁部落開或關、開始計時、響了、休息完：半頁跟著收
            .onChange(of: covered) { _, opens in desk.trip.closeAll(keepsCamp: opens) }
            .onChange(of: model.phase) { _, _ in desk.trip.closeAll() }
            .task { await openForShot() }
    }

    /// 整張地圖自己掛一個看不見的底，不跟半頁掛在同一個 View 上，才不會互相擋。
    private var wholeHost: some View {
        @Bindable var trip = desk.trip
        return Color.clear
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .fullScreenCover(isPresented: $trip.inWhole, onDismiss: openCamp) {
                LandScreen().environment(desk)
            }
    }

    /// 整張收好了才開整頁部落：一個還沒收就開下一個，系統會丟掉後面那個。
    private func openCamp() {
        if desk.trip.camp != nil, model.phase == .idle {
            onTribe()
        }
    }

    private func refreshBoth() {
        guard let book, book.isOn, let trips,
              !desk.isCurrent(plots: book.plots, sheet: trips.sheet) else { return }
        desk.refresh(model.state, book: book, trips: trips, now: TimeText.nowMillis())
    }

    private func refresh() {
        guard let book, book.isOn, let trips else { return }
        let now = TimeText.nowMillis()
        desk.trip.refresh(model.state, book: trips, plots: book.plots, now: now)
    }

    /// 開發版截圖走查：排版好了再開，跟用手點同一條路。
    private func openForShot() async {
        guard let shot = LaunchOptions.tripShot else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs * 2))
        switch shot {
        case .lit:
            aim(desk.trips?.news.keys.min { $0.isBefore($1) })
        case .match:
            aim(desk.trips.flatMap { LandScene($0).fits.min { $0.isBefore($1) } })
        case .ask:
            desk.trip.panel = desk.trips?.ask.map { .ask($0) }
        case .things, .thingsMix:
            desk.trip.panel = .things
        case .whole:
            desk.trip.inWhole = true
        case .restAsk, .restReply, .restMix, .restMade, .restFlop, .restSecond:
            break
        }
    }

    /// 截圖走查：替他點這一格，底板那行就講這格。
    private func aim(_ spot: LandSpot?) {
        if let trips, let spot {
            desk.trip.touch(spot, book: trips)
        }
    }
}
