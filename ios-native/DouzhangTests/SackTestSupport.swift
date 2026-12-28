@testable import Douzhang
import Foundation

/// 開包測試共用：等級寫成字母、造得出指定等級的趟、固定種子的亂數。
enum SackSample {
    static func grade(_ letter: Character) -> SackGrade {
        switch letter {
        case "S": .s
        case "A": .a
        case "B": .b
        default: .c
        }
    }

    static func grades(_ text: String) -> [SackGrade] {
        text.map { grade($0) }
    }

    /// 沒有包的寫成「-」。
    static func text(_ grades: [SackGrade?]) -> String {
        grades.map { grade in
            guard let grade else { return "-" }
            return ["C", "B", "A", "S"][grade.rawValue]
        }.joined()
    }

    /// 那一刻起往後一毫秒一毫秒找，查表剛好是這一級的一趟。編號照真的規矩從開始時刻來。
    static func bean(
        _ letter: Character,
        at time: Millis,
        len: Double = 25,
        typeId: String = "t1"
    ) -> Bean {
        let wanted = grade(letter)
        var start = time
        while SackRule.grade(minutes: len, roll: SackDice.roll(Store.recordId(start))) != wanted {
            start += 1
        }
        return plain(at: start, len: len, typeId: typeId)
    }

    /// 往後挪幾毫秒，讓這一趟查表是 C、不多帶：不是在測開包的測試，份數才算得準。
    static func quiet(_ bean: Bean) -> Bean {
        var made = bean
        while let grade = raw(made), grade != .c {
            made.keptAt += 1
        }
        return made
    }

    /// 這一趟查表是哪一級（還沒看保底）。
    static func raw(_ bean: Bean) -> SackGrade? {
        SackRule.grade(minutes: Tribe.minutes(bean), roll: SackDice.roll(Tribe.key(of: bean)))
    }

    /// 拆成一顆九分鐘的幾顆，加起來一樣長：都不到十分鐘，沒有包。
    static func crumbs(_ bean: Bean) -> [Bean] {
        let most = SackRule.minMinutes - 1
        return stride(from: 0, to: bean.len, by: most).map { past in
            var part = bean
            part.len = min(most, bean.len - past)
            part.keptAt = bean.keptAt - (bean.len - past - part.len) * Moment.minute
            part.start = part.keptAt - part.len * Moment.minute
            return part
        }
    }

    /// 不挑等級的一趟。
    static func plain(at start: Millis, len: Double, typeId: String = "t1") -> Bean {
        Bean(
            keptAt: start + len * Moment.minute,
            typeId: typeId,
            len: len,
            clue: "",
            notes: [],
            pings: [],
            flow: 0,
            start: start,
            id: Store.recordId(start)
        )
    }

    /// 11 月的某一天從某一點起，一小時一趟，每一趟查表是哪一級照字母。
    static func hourly(
        _ text: String,
        day: Int = 3,
        from hour: Int = 0,
        len: Double = 25,
        typeId: String = "t1"
    ) -> [Bean] {
        text.enumerated().map { index, letter in
            let time = Moment.local(2026, 11, day, hour + index)
            return bean(letter, at: time, len: len, typeId: typeId)
        }
    }

    /// 這幾趟最後的等級，照給的順序。
    static func done(_ beans: [Bean], in hauls: SackHauls) -> String {
        text(beans.map { hauls.byBean[Tribe.key(of: $0)]?.grade })
    }
}

/// 固定種子的骰子：每次跑都是同一串，壞了才重現得出來。
struct SackTestRandom: RandomNumberGenerator {
    var seed: UInt64

    mutating func next() -> UInt64 {
        seed &+= 0x9E37_79B9_7F4A_7C15
        var mix = seed
        mix = (mix ^ (mix >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mix = (mix ^ (mix >> 27)) &* 0x94D0_49BB_1331_11EB
        return mix ^ (mix >> 31)
    }
}
