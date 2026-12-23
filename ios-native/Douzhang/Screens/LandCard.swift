import Accessibility
import SwiftUI

/// 見聞卡：村民走到哪、遇到什麼，走了幾格就一格一格看。上面一條小地圖霧散開，下面圖、名字、那句話，
/// 第一張多一行這顆換到的物資。紮營、沒有出門的那顆用同一張，只是沒有小地圖。
/// 字放大放不下時只有上半捲，按鈕一直看得到。
struct LandCard: View {
    var last: TripLast
    var shot: TripSnapshot
    /// 最後那顆的標籤被刪掉時是 nil：不講物資
    var gain: TribeGain?
    var restStart: Millis
    /// 最後一格的按鈕寫什麼：看後面接的是哪一張
    var closeLabel: String
    var onClose: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 看到第幾格
    @State private var index = 0
    @State private var risen = false
    /// 帶東西回來的那一下輕震
    @State private var cheers = 0

    private var stops: [LandStop] {
        guard case let .walked(stops)? = last.end else { return [] }
        return stops
    }

    private var stop: LandStop? {
        stops.indices.contains(index) ? stops[index] : nil
    }

    var body: some View {
        VStack(spacing: Tokens.Layout.group) {
            ScrollView {
                VStack(spacing: Tokens.Layout.group) {
                    if let stop {
                        strip(stop)
                    }
                    HStack(spacing: Tokens.Layout.group) {
                        picture
                        lines
                    }
                }
                .background(PromptTouches())
            }
            .scrollBounceBehavior(.basedOnSize)
            TripPill(label: hasMore ? WordsTrip.nextStop : closeLabel, strong: true, action: next)
        }
        .modifier(TribeCardLook())
        .haptic(.impact(weight: .light), trigger: cheers)
        .task(id: index) { await rise() }
        .task { await openForShot() }
    }

    private var hasMore: Bool {
        index + 1 < stops.count
    }

    /// 從別頁回來、重開 app 不重演也不震；同一次休息裡往下看的每一格都演。
    private var isFresh: Bool {
        index > 0 || TimeText.nowMillis() - restStart < Tokens.TribePage.gainWindowMs
    }

    private var face: TripFace {
        TripFace(last, stop: stop, gain: gain)
    }

    private func strip(_ stop: LandStop) -> some View {
        LandStrip(
            shot: shot,
            spot: stop.spot,
            // 拿客人東西的那格早就走開過，不用蓋霧
            later: stops.dropFirst(index + 1).filter { $0.guest == nil }.map(\.spot),
            plays: isFresh && !reduceMotion && stop.guest == nil,
            wait: index == 0 ? Tokens.Motion.pageSettle : Tokens.LandPage.veilWait
        )
        .id(index)
    }

    // MARK: 圖與字

    private var picture: some View {
        art
            .scaleEffect(risen ? 1 : Tokens.Motion.celebrateFrom, anchor: .bottom)
            .opacity(risen ? 1 : 0)
    }

    @ViewBuilder private var art: some View {
        let size = Tokens.TripPage.cardIcon
        if let sprite = face.sprite {
            PixelTripIcon(sprite: sprite, size: size)
        } else if let gain, !gain.isFirst {
            // 沒有出門的那顆：那種物資蓋得出來的小東西
            PixelIcon(
                god: TribeRule.god(gain.typeId),
                tier: 0,
                color: gain.color,
                built: true,
                size: size
            )
        } else {
            PixelFire(size: size)
        }
    }

    private var lines: some View {
        let now = face
        return VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
            if let team = stop.flatMap({ WordsTrip.team($0) }) {
                Text(team)
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
            if let title = now.title {
                Text(title)
                    .font(Tokens.Fonts.bodyStrong)
                    .foregroundStyle(Tokens.Colors.textPrimary)
            }
            ForEach([now.line, now.extra].compactMap { $0 }, id: \.self) { line in
                Text(line)
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.textPrimary)
            }
            ForEach(smalls, id: \.self) { line in
                Text(line)
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// 換到的物資、到了新時代、這趟才到的客人，只寫在第一張。
    private var smalls: [String] {
        guard index == 0 else { return [] }
        let goods = last.end == nil ? nil : gain.map { WordsTrip.goods($0, haul: last.haul) }
        let era = gain?.era.map { WordsTribeUI.eraOpened($0) }
        return [goods, era, last.came.map { WordsGuest.arrived($0) }].compactMap { $0 }
    }

    // MARK: 往下看

    private func next() {
        guard hasMore else {
            onClose()
            return
        }
        risen = false
        index += 1
        if let stop {
            let team = WordsTrip.team(stop).map { "\($0)，" } ?? ""
            let text = "\(team)\(WordsTrip.cardTitle(stop))。\(WordsLand.line(stop))"
            AccessibilityNotification.Announcement(text).post()
        }
    }

    /// 開發版截圖走查：看到第二格。
    private func openForShot() async {
        guard LaunchOptions.tripShot == .restSecond else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs * 2))
        if hasMore {
            next()
        }
    }

    /// 等換頁停穩再彈，才看得到。減少動態時不彈，照樣震。
    /// 固定的、抽到的才震；風景、腳印、帳篷不震。
    private func rise() async {
        guard isFresh else {
            risen = true
            return
        }
        if reduceMotion {
            risen = true
        }
        let wait = index == 0 ? Tokens.Motion.pageSettle : Tokens.LandPage.veilWait
        try? await Task.sleep(for: .seconds(wait))
        guard !Task.isCancelled else { return }
        if stop?.find != nil || stop?.guest != nil {
            cheers += 1
        }
        withAnimation(reduceMotion ? nil : Tokens.Motion.celebrate) {
            risen = true
        }
    }
}
