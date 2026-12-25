import Foundation

/// 桌面與鎖定畫面的小工具該寫什麼：把現在的狀態寫成一包（WidgetPack），小工具只排版。
/// 純函式；寫檔、叫系統重畫在 App/WidgetShelf。哪一態、起訖時刻用動態島那張卡同一份（LivePlan.card）。
enum WidgetPlan {
    private static let minutesPerHour = 60
    private static let secondsPerDay: TimeInterval = 86400

    static func pack(_ state: AppState, now: Millis, palette: PixelPalette = .plum) -> WidgetPack {
        let beans = state.days[Store.dayKey(now)]?.beans ?? []
        let minutes = Int(beans.reduce(0) { $0 + Tribe.minutes($1) }.rounded())
        return WidgetPack(
            card: LivePlan.card(state, now: now),
            doing: state.focusRun?.doing ?? "",
            today: today(minutes: minutes, trips: beans.count, until: dayEnd(now)),
            words: words(),
            inks: inks(palette)
        )
    }

    /// 今天多久要怎麼寫：滿一小時「1:20」，不滿寫分鐘數、後面接「分」。
    /// 今天還沒做過（不到一分鐘）回 nil：小工具不寫數字，不出現 0。
    static func today(minutes: Int, trips: Int, until: Date) -> WidgetToday? {
        guard minutes >= 1 else { return nil }
        let hours = minutes / minutesPerHour
        let rest = minutes % minutesPerHour
        return WidgetToday(
            digits: hours >= 1 ? "\(hours):" + Store.zeroPadded(rest, width: 2) : "\(rest)",
            hasUnit: hours < 1,
            long: Words.duration(Double(minutes)),
            trips: Words.beansCount(trips),
            until: until
        )
    }

    /// 今天到哪一刻結束：下一個換日的時刻（一天從 Params.dayStartHour 點開始，跟 Store.dayKey 同一條）。
    static func dayEnd(_ now: Millis) -> Date {
        let calendar = Store.localCalendar()
        let offset = Params.dayStartHour * Params.msPerHour / Params.msPerSecond
        let start = calendar.startOfDay(for: Store.date(now).addingTimeInterval(-offset))
        let next = calendar.date(byAdding: .day, value: 1, to: start)
            ?? start.addingTimeInterval(secondsPerDay)
        return next.addingTimeInterval(offset)
    }

    static func words() -> WidgetWords {
        WidgetWords(
            appName: Words.appName,
            today: Words.today,
            minute: Words.widgetMinute,
            left: Words.widgetLeft,
            start: Words.start,
            ripe: Words.liveRipe,
            dot: Words.widgetDot
        )
    }

    /// 色碼都從 Tokens 抄：紙與主按鈕跟著主題那一組；天與地用石器時代的（部落小圖還沒有時才用得到）。
    static func inks(_ palette: PixelPalette = .plum) -> WidgetInks {
        let pixel = Tokens.Pixel.self
        let look = Tokens.TribeArt.stoneLook
        return WidgetInks(
            soil: tint(pixel.soilTint),
            // 土棕底上的字：淺色外觀用羊皮紙色，深色外觀用字色（深色的紙是暗的，當不了字）
            onSoil: mixed(light: palette.parch, dark: pixel.inkTint),
            onSoilSub: mixed(light: palette.parchLo, dark: pixel.inkSubTint),
            paper: tint(palette.parch),
            line: tint(pixel.lineTint),
            ink: tint(pixel.inkTint),
            inkSub: tint(pixel.inkSubTint),
            button: tint(palette.main),
            onButton: tint(palette.onMain),
            bar: tint(pixel.goldTint),
            track: tint(palette.parchLo),
            sky: tint(look.sky),
            ground: tint(look.ground),
            ridge: tint(look.ridge),
            fire: fire()
        )
    }

    /// 營火用到的那幾個字各是什麼顏色。
    private static func fire() -> [String: WidgetTint] {
        var found: [String: WidgetTint] = [:]
        for key in Set(LogoFireGrid.lit.joined()) {
            if let pair = Tokens.TribeArt.palette[key] {
                found[String(key)] = tint(pair)
            }
        }
        return found
    }

    private static func tint(_ pair: TintPair) -> WidgetTint {
        WidgetTint(light: LivePlan.hex(pair.light), dark: LivePlan.hex(pair.dark))
    }

    private static func mixed(light: TintPair, dark: TintPair) -> WidgetTint {
        WidgetTint(light: LivePlan.hex(light.light), dark: LivePlan.hex(dark.dark))
    }
}
