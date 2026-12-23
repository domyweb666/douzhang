import SwiftUI

/// 整張地圖：待機右上「看整張」打開的一頁。可以拖，也可以點格子決定方向，跟首頁點的是同一件事。
/// 開始計時、響了就自己收（HomeTrip）。
struct LandScreen: View {
    @Environment(TribeDesk.self) private var desk
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(\.dismiss) private var dismiss
    @State private var listsWalked = false

    var body: some View {
        ZStack(alignment: .top) {
            Tokens.Colors.background.ignoresSafeArea()
            if let shot = desk.trips {
                map(shot)
                LandTopFade()
                    .frame(maxHeight: .infinity, alignment: .top)
                    .ignoresSafeArea()
                VStack {
                    LandPill(label: Words.close) { dismiss() }
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    Spacer(minLength: .zero)
                    status(shot)
                }
                .padding(.horizontal, Tokens.Layout.screenMargin)
                .padding(.vertical, Tokens.Space.m)
            }
        }
        // 點家那一格的那句只在這一頁講，關掉之後底板回到平常那行
        .onDisappear { desk.trip.hush() }
    }

    private func map(_ shot: TripSnapshot) -> some View {
        GeometryReader { proxy in
            LandScroll(
                shot: shot,
                rim: LandFrame.rim(shot.map, filling: proxy.size),
                onTap: { touch($0) }
            )
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WordsLand.wholeTitle)
        .accessibilityChildren {
            LandSpoken(
                shot: shot,
                isOpen: listsWalked,
                onTap: { touch($0) },
                onWalked: { listsWalked.toggle() }
            )
        }
    }

    /// 不收點擊：蓋住的那幾格照樣點得到、拖得動。
    private func status(_ shot: TripSnapshot) -> some View {
        Text(desk.trip.note ?? WordsLand.status(shot))
            .font(Tokens.Fonts.body)
            .foregroundStyle(Tokens.Colors.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .modifier(TribeCardLook())
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .allowsHitTesting(false)
    }

    private func touch(_ spot: LandSpot) {
        if let trips {
            desk.trip.touch(spot, book: trips)
        }
        // 還能改建的據點：先收掉這一頁，HomeTrip 再開整頁部落
        if desk.trip.camp != nil {
            dismiss()
        }
    }
}
