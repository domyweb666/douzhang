import SwiftUI

private typealias Art = Tokens.TribeArt

/// 場景的點擊與讀屏：泡泡、精怪、地塊。
extension PixelField {
    /// 泡泡現在看不看得到：村民出門時沒有人在等著問
    var showsAsk: Bool {
        asking && trek == nil
    }

    /// 客人點不點得到：村民出門時沒有人在家招待
    var showsGuests: Bool {
        trek == nil && !guests.isEmpty
    }

    /// 還在出沒、會在地面上走的那幾隻（學會的換成儀式，不算）
    private var roaming: [TribeSpiritKind] {
        TribeSpiritKind.allCases.filter { spirits.contains($0) && !learned.contains($0) }
    }

    /// 精怪走到哪用的時刻（秒）。停著的時候畫的與點的都用同一個固定時刻，
    /// 不然畫面停在一個地方、點擊照現在的時刻算，會點不到。
    /// 村民出門時從頭到尾都固定：走完那一刻這一層會停，不固定牠會跳一下
    func roamTime(_ date: Date) -> Double {
        stopped || trek != nil ? Art.roamRest : date.timeIntervalSinceReferenceDate
    }

    /// 點下去：照疊在前面的先後，泡泡、精怪，都不是才算地塊
    func touch(_ point: CGPoint, grid: PixelFieldGrid) {
        if showsAsk, grid.askFrame.contains(point) {
            onAsk()
            return
        }
        if let onGuest, showsGuests, grid.isGuest(point, count: guests.count) {
            onGuest()
            return
        }
        let time = roamTime(Date.now)
        let found = roaming.first { grid.frame(of: $0, time: time).contains(point) }
        if let found {
            onSpirit(found)
        } else if let plot = grid.plot(at: point) {
            onTap(plot)
        }
    }

    /// 讀屏用的看不見的元件：一塊地一個，位置跟畫出來的格子對齊，點兩下等於點那塊地；
    /// 還在出沒的精怪一隻一個，位置是此刻的框，不跟著走；泡泡一個
    func spoken(_ grid: PixelFieldGrid) -> some View {
        let time = roamTime(Date.now)
        return ZStack {
            ForEach(spokenPlots, id: \.self) { index in
                unseen(grid.frame(of: index), says: label(index)) { onTap(index) }
            }
            ForEach(roaming, id: \.self) { kind in
                unseen(grid.frame(of: kind, time: time), says: spiritLabel(kind)) {
                    onSpirit(kind)
                }
            }
            if showsAsk {
                unseen(grid.askFrame, says: askLabel) { onAsk() }
            }
            if let onGuest, showsGuests {
                ForEach(guests.indices, id: \.self) { seat in
                    let frame = grid.guestFrame(seat)
                    unseen(frame, says: guestLabel(guests[seat])) { onGuest() }
                }
            }
            if !goodies.isEmpty, !goodyLabel.isEmpty {
                shelf(grid)
            }
        }
    }

    /// 客人留下的東西：讀屏念一次有哪些，沒有動作
    private func shelf(_ grid: PixelFieldGrid) -> some View {
        let frame = grid.goodyFrame
        return Color.clear
            .frame(width: frame.width, height: frame.height)
            .accessibilityElement()
            .accessibilityLabel(goodyLabel)
            .position(x: frame.midX, y: frame.midY)
    }

    private func unseen(
        _ frame: CGRect,
        says text: String,
        action: @escaping () -> Void
    ) -> some View {
        Color.clear
            .frame(width: frame.width, height: frame.height)
            .accessibilityElement()
            .accessibilityLabel(text)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
            .position(x: frame.midX, y: frame.midY)
    }

    /// 畫面上排幾排：照時代，但有東西的地塊一定排得到
    var rows: Int {
        TribeLand.shownRows(era: era, plots: plots)
    }

    /// 讀屏要念哪幾塊（只有畫面上排到的）：有東西的、空的每塊一個；
    /// 還沒開墾的每排只念第一塊，不然同一句要聽六次
    private var spokenPlots: [Int] {
        let columns = max(1, TribeRule.gridColumns)
        var lockedRows: Set<Int> = []
        return plots.indices.prefix(rows * columns).filter { index in
            guard case .locked = plots[index] else { return true }
            return lockedRows.insert(index / columns).inserted
        }
    }
}
