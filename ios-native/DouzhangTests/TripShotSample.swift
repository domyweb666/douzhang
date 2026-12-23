@testable import Douzhang
import XCTest

/// 畫面測試共用的一份出門內容：只有營火、還沒走開任何一格。要什麼自己再改那幾欄，
/// TripSnapshot 多一欄的時候只有這裡要補。
enum TripShotSample {
    static func blank(_ map: LandMap = LandMaker.map(7)) -> TripSnapshot {
        TripSnapshot(
            map: map,
            open: [:],
            edge: [],
            signs: [:],
            trips: 1,
            stand: .home,
            target: nil,
            next: nil,
            far: nil,
            isDone: false,
            found: [:],
            made: [:],
            items: [.fire],
            fresh: [],
            people: 1,
            tales: [],
            ask: nil,
            last: nil
        )
    }
}
