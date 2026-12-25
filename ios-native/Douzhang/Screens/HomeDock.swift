import SwiftUI

/// 待機那頁下面的底板（部落開著時）：在做什麼、大時間、一行狀態、背景音・開始・標籤。
/// 後面是地圖（HomeLand）；整塊底板的框往後送，地圖才知道看得到的地方到哪裡。
/// 上面的空白處不加底色、不加 contentShape，點擊要落到地圖上。
struct HomeDock<Doing: View, Clock: View, Once: View>: View {
    var type: TagType
    var onTag: () -> Void
    var onSound: () -> Void
    @ViewBuilder var doing: Doing
    @ViewBuilder var clock: Clock
    /// 大時間改過時的那行小字
    @ViewBuilder var once: Once
    @Environment(AppModel.self) private var model
    @Environment(TribeDesk.self) private var desk: TribeDesk?

    var body: some View {
        VStack(spacing: .zero) {
            // 字再大，上面也要露出幾排地圖
            Spacer(minLength: Tokens.LandPage.rowsLeast * Tokens.Land.cell)
            panel
        }
    }

    private var panel: some View {
        VStack(spacing: Tokens.Layout.item) {
            VStack(spacing: .zero) {
                doing
                clock
                once
            }
            status
            shutter
        }
        .padding(.top, Tokens.Space.m)
        .padding(.bottom, Tokens.Space.m)
        .frame(maxWidth: .infinity)
        .background {
            UnevenRoundedRectangle(
                topLeadingRadius: Tokens.Shape.radiusSheet,
                topTrailingRadius: Tokens.Shape.radiusSheet
            )
            .fill(Tokens.Colors.background)
            .padding(.horizontal, -Tokens.Layout.screenMargin)
            .ignoresSafeArea(edges: .bottom)
        }
        .anchorPreference(key: TribeSkylineKey.self, value: .bounds) { $0 }
    }

    /// 作廢後那行事實先講，再來是剛點的那一格，平常講往哪走。永遠留兩行高，換句子時地圖不會跳。
    private var status: some View {
        Text(line)
            .font(Tokens.Fonts.sub)
            .foregroundStyle(Tokens.Colors.textSecondary)
            .multilineTextAlignment(.center)
            .lineLimit(Tokens.LandPage.statusLines, reservesSpace: true)
            .minimumScaleFactor(Tokens.Home.shrink)
            .frame(maxWidth: .infinity)
    }

    private var line: String {
        if let fact = model.idleLine {
            return fact
        }
        guard let desk, let shot = desk.trips else { return "" }
        return desk.trip.note ?? WordsLand.status(shot)
    }

    private var shutter: some View {
        let settings = model.state.settings
        return HStack(alignment: .top, spacing: Tokens.Layout.group) {
            RoundIconButton(
                face: .line(.music),
                label: Words.ambienceChip(settings.ambience),
                a11yLabel: Words.ambienceTitle,
                a11yValue: Words.ambienceKind(settings.ambience),
                quiet: true,
                action: onSound
            )
            .frame(width: Tokens.Home.roundColumn)
            if settings.demo {
                BigButton(label: Words.startTest(Machine.devType.len)) {
                    model.start(typeId: Machine.devTypeId)
                }
            } else {
                BigButton(label: Words.start) { model.start() }
            }
            RoundIconButton(
                face: .swatch(model.state.tint(of: type)),
                label: type.name,
                a11yLabel: Words.taskType,
                a11yValue: type.name,
                quiet: true,
                action: onTag
            )
            .frame(width: Tokens.Home.roundColumn)
        }
    }
}
