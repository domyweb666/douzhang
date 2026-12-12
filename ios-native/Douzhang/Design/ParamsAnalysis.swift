import Foundation

/// 分析頁重做（.analytics/2026-12-13-分析頁重做.md）的門檻與切法。都是起點數字，量到真資料再調。
/// 看多少天在 Params.Insight.recentDays；長度、記一筆的門檻沿用 Params.Insight。
extension Params {
    enum Analysis {
        /// 第 1 張：專注時間差不到幾分鐘算「差不多」
        static let sameMinutes = 10.0
        /// 第 1 張：平常的範圍看過去幾段、至少幾段有番茄才畫
        static let usualPeriods = 4
        static let usualMin = 3
        /// 第 1 張：斷了一陣子回來時，最多往前找幾段有番茄的
        static let backLookup = 26
        /// 一段最多幾天（月最長 31 天）：日期鍵讀不懂時一段一段往後數不會停，數到這裡就停
        static let monthDaysMax = 31
        /// 第 3 張：上午從幾點開始、一段幾小時、一天切幾段（上午、下午、晚上、深夜）
        static let slotFirstHour = 6
        static let slotHours = 6
        static let slotCount = 4
        /// 第 3 張：用滿幾天、收下幾顆才說哪個時段收下最多；最多的要比第二多幾倍
        static let slotDays = 14
        static let slotBeans = 20
        static let slotLead = 1.3
        /// 第 3 張：要比作廢的時段各至少幾筆（收下加作廢）、作廢占的比例至少差多少
        static let slotVoidMin = 10
        static let slotVoidGap = 0.3
        /// 第 4 張：前幾分鐘算「前段」；作廢至少幾筆才說幾顆裡幾顆停在前段
        static let earlyMinutes = 10
        static let stopMin = 5
        /// 第 4 張：第一週作廢不超過幾顆時，一顆一顆寫停在第幾分鐘
        static let stopListMax = 3
        /// 第 4 張的時間軸一格幾分鐘；全長超過 stopWideFrom 分改成寬的那種，格子才不會太擠
        static let stopBin = 5
        static let stopBinWide = 10
        static let stopWideFrom = 60.0
        /// 第 4 張：一格最多疊幾顆點，多的寫成「+幾」；超過幾格點改小一號
        static let stopRows = 6
        static let stopRoomyColumns = 12
        /// 第 4 張：刻度至少隔全長的幾分之一，字才不會擠在一起
        static let axisSpread = 6
        /// 第 5 張：延長、作廢至少幾次才寫進第一行
        static let lengthLeadMin = 3
    }
}
