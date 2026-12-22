import SwiftUI

/// 首頁上跟出門探險有關的那一層：三種半頁掛在這裡，出門紀錄、選的地方變了就重算出門那一份。
/// 番茄、標籤、地塊變了由 HomeTribe 一起算，這裡不重複。
struct HomeTrip: ViewModifier {
    var desk: TribeDesk
    /// 整頁部落蓋在上面：半頁由那一頁自己開
    var covered: Bool
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .background { TripPanelHost(desk: desk, presents: !covered) }
            .onChange(of: trips?.sheet) { _, _ in refresh() }
            .onChange(of: trips?.chosen) { _, _ in refresh() }
            // 提問要隔天才問：放著過夜再打開，換了一天就重算
            .onChange(of: scenePhase) { _, next in
                if next == .active, desk.trip.isStale(now: TimeText.nowMillis()) {
                    refresh()
                }
            }
            // 整頁部落開或關、開始計時、響了、休息完：半頁跟著收
            .onChange(of: covered) { _, _ in desk.trip.closeAll() }
            .onChange(of: model.phase) { _, _ in desk.trip.closeAll() }
            .task { await openForShot() }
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
        case .plan:
            desk.trip.panel = .plan
        case .ask:
            desk.trip.panel = desk.trips?.ask.map { .ask($0) }
        case .item:
            desk.trip.panel = desk.trip.shelf.first.map { .item($0) }
        case .book, .restAsk, .restReply:
            break
        }
    }
}

/// 擺了東西時地平線往下讓幾點：十二格，才不會壓到出門膠囊。
enum TripShelfRoom {
    /// ground 是沒讓之前地面多高。地面變矮格子也會跟著變小（PixelFieldGrid.unit），
    /// 所以用讓完之後的格子大小算，不會多讓。
    static func drop(
        ground: CGFloat,
        width: CGFloat,
        displayScale: CGFloat,
        items: [TripItem]
    ) -> CGFloat {
        guard !items.isEmpty else { return 0 }
        let art = Tokens.TribeArt.self
        let rows = Tokens.TripPage.shelfRows
        let dense = PixelFieldLayout.density(displayScale)
        let across = PixelFieldLayout.pixels(width, scale: dense) / art.sceneColumns
        let down = PixelFieldLayout.pixels(ground, scale: dense) / (art.fieldRows + rows)
        return CGFloat(rows * max(1, min(across, down))) / dense
    }
}
