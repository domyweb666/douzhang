import SwiftUI

/// 待機那頁後面的地圖：鋪滿整頁，停在上次走到的地方，下面被底板蓋住的不算。
/// 不能拖，左右滑是換頁：這裡只准掛 SpatialTapGesture，不准掛任何拖曳，也不包捲動區。
/// 部落關掉就不畫。左右滑到一半、整頁部落或整張地圖蓋著時停掉走動（HomeTribeScene 的做法）。
struct HomeLand: View {
    /// 底板的框（TribeSkylineKey）：地圖看得到的地方到它的上緣為止
    var dock: Anchor<CGRect>?
    /// 整頁部落蓋在上面
    var covered: Bool
    /// 點家那一格：開整頁部落
    var onHome: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(PagerMotion.self) private var pager: PagerMotion?
    /// 讀屏：走過的地方攤開了沒
    @State private var listsWalked = false

    private var away: Bool {
        guard let pager else { return model.page != .home }
        return pager.rest != .home
    }

    var body: some View {
        if let book, book.isOn, let dock, let desk, let shot = desk.trips {
            GeometryReader { proxy in
                let edge = proxy[dock].minY
                map(shot, desk: desk, size: proxy.size, edge: edge)
            }
            .overlay(alignment: .top) { LandTopFade() }
            .padding(.horizontal, -Tokens.Layout.screenMargin)
            .ignoresSafeArea(edges: .vertical)
            .haptic(.selection, trigger: trips?.target)
        }
    }

    private func map(
        _ shot: TripSnapshot,
        desk: TribeDesk,
        size: CGSize,
        edge: CGFloat
    ) -> some View {
        let center = CGPoint(x: size.width / 2, y: (edge + Tokens.LandPage.mapDrop) / 2)
        let frame = LandFrame(spot: shot.stand, center: center, size: size)
        return LandCanvas(
            scene: LandScene(shot),
            top: frame.top,
            columns: frame.columns,
            rows: frame.rows,
            paused: away || covered || desk.trip.inWhole
        )
        .offset(frame.offset)
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipped()
        .contentShape(Rectangle())
        .gesture(
            SpatialTapGesture().onEnded { tap in
                guard tap.location.y < edge else { return }
                touch(frame.spot(at: tap.location), desk: desk)
            }
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WordsLand.mapSpoken)
        .accessibilityChildren {
            LandSpoken(
                shot: shot,
                isOpen: listsWalked,
                onTap: { touch($0, desk: desk) },
                onWalked: { listsWalked.toggle() }
            )
        }
    }

    private func touch(_ spot: LandSpot, desk: TribeDesk) {
        guard spot != .home else {
            onHome()
            return
        }
        // 作廢後那行事實讓位給剛點的這一格
        model.idleLine = nil
        if let trips {
            desk.trip.touch(spot, book: trips)
        }
        // 還能改建的據點：開整頁部落，半頁由那一頁接著開
        if desk.trip.camp != nil {
            onHome()
        }
    }
}

/// 待機那頁右上角：東西、看整張。部落關掉、還沒算好就不畫。
struct HomeLandPills: View {
    var desk: TribeDesk

    var body: some View {
        if let shot = desk.trips {
            VStack(alignment: .trailing, spacing: Tokens.Layout.item) {
                LandPill(label: WordsTrip.things(shot.items.count)) {
                    desk.trip.panel = .things
                }
                LandPill(label: WordsLand.whole) {
                    desk.trip.inWhole = true
                }
            }
        }
    }
}

/// 浮在地圖上的膠囊：卡片底色，壓在霧上也看得清楚。
struct LandPill: View {
    var label: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(Tokens.Fonts.chip)
                .monospacedDigit()
                .foregroundStyle(Tokens.Colors.textPrimary)
                .lineLimit(1)
                .frame(minHeight: Tokens.Shape.tapMin)
                .padding(.horizontal, Tokens.Layout.cardPad)
                .background(Tokens.Colors.card, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        // 字再放大，左右兩邊的膠囊會碰在一起
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}
