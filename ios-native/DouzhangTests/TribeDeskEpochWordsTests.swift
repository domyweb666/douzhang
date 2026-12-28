@testable import Douzhang
import XCTest

/// 那句話與蓋東西
extension TribeDeskEpochTests {
    func test還沒講就離開先講換到什麼回來才講新時代() throws {
        let desk = makeDesk()
        keep(desk, isResting: false)
        let gain = try XCTUnwrap(desk.snapshot?.lastGain)
        desk.dropKneel(speaks: true)
        XCTAssertEqual(desk.toast?.text, WordsTribeUI.gain(gain))
        desk.tellEra(.idle)
        XCTAssertEqual(desk.toast?.text, farming)
        // 只講一次
        desk.closeAll()
        desk.tellEra(.idle)
        XCTAssertNil(desk.toast)
    }

    func test先只講換到什麼離開再回來補講新時代() throws {
        let desk = makeDesk()
        keep(desk, isResting: false)
        let gain = try XCTUnwrap(desk.snapshot?.lastGain)
        desk.greet(now: gain.time + 1000)
        XCTAssertEqual(desk.toast?.text, WordsTribeUI.gain(gain))
        // 沒離開過就沒有欠
        desk.tellEra(.idle)
        XCTAssertEqual(desk.toast?.text, WordsTribeUI.gain(gain))
        desk.dropKneel(speaks: true)
        XCTAssertEqual(desk.toast?.text, WordsTribeUI.gain(gain))
        desk.tellEra(.idle)
        XCTAssertEqual(desk.toast?.text, farming)
    }

    /// 休息時收下、按「回來了」、布條還沒展開就進地窖：回來才講
    func test休息時收下回來了之後離開也欠一句() {
        let desk = makeDesk()
        keep(desk)
        desk.dropKneel(speaks: true)
        XCTAssertNil(desk.toast)
        XCTAssertEqual(desk.epoch.debt, .farming)
        // 又蓋住一次，還沒講的留著
        desk.dropKneel(speaks: true)
        desk.tellEra(.idle)
        XCTAssertEqual(desk.toast?.text, farming)
        XCTAssertNil(desk.epoch.debt)
    }

    func test休息那頁自己有一行又開始計時退回去了都不補講() {
        for phase in [Phase.rest, .focus, .bell] {
            let desk = makeDesk()
            keep(desk)
            desk.dropKneel(speaks: true)
            desk.tellEra(phase)
            desk.tellEra(.idle)
            XCTAssertNil(desk.toast)
        }
        let back = makeDesk()
        keep(back)
        back.dropKneel(speaks: true)
        refresh(back, days: 3)
        back.tellEra(.idle)
        XCTAssertNil(back.toast)
        // 不是看不到了才收的（又開始計時、部落關掉）沒有欠
        let quiet = makeDesk()
        keep(quiet)
        quiet.dropKneel()
        XCTAssertNil(quiet.epoch.debt)
    }

    func test布條展開過就沒有欠() throws {
        let desk = makeDesk()
        keep(desk)
        let play = try XCTUnwrap(desk.epoch.play)
        play.paces.isFlagged = true
        desk.dropKneel(speaks: true)
        XCTAssertNil(desk.epoch.debt)
    }

    func test讀屏那句由誰念收下時就決定好() {
        let desk = makeDesk()
        // 減少動態、直接回待機：「進倉庫了」那句連著講，布條不念
        keep(desk, isResting: false, isStill: true)
        XCTAssertTrue(desk.epoch.isTold)
        drop(desk)
        let rest = makeDesk()
        keep(rest, isStill: true)
        XCTAssertFalse(rest.epoch.isTold)
        drop(rest)
        let usual = makeDesk()
        keep(usual, isResting: false)
        XCTAssertFalse(usual.epoch.isTold)
        drop(usual)
    }

    func test減少動態沒有震動只有開包一聲咚那句話一次講完() async throws {
        let desk = makeDesk()
        keep(desk, isResting: false, isStill: true)
        XCTAssertEqual(desk.plateEra, .farming)
        try await Task.sleep(for: .seconds(0.5))
        let play = try XCTUnwrap(desk.epoch.play)
        XCTAssertTrue(play.showsBanner)
        XCTAssertEqual(desk.toast?.text.hasSuffix(farming), true)
        XCTAssertNil(desk.epoch.debt)
        // 這一趟有包：減少動態只淡入面板、一聲咚（KK 開包規格 5.4），其他都沒有
        var feel = TribeRitePulse()
        feel.tone = TribeTone(count: 1, isPop: false, loud: 1)
        XCTAssertEqual(desk.feel, feel)
        try await Task.sleep(for: .seconds(Tokens.Era.stillTime))
        XCTAssertNil(desk.epoch.play)
        drop(desk)
    }

    func test演的時候蓋東西直接蓋好不疊() throws {
        let desk = makeDesk()
        desk.watch(UUID(), isOn: true)
        keep(desk)
        let offers = desk.snapshot?.offers ?? []
        let offer = try XCTUnwrap(offers.first { $0.typeId == "t1" && $0.tier == 0 })
        desk.tap(0)
        desk.start(offer, state: TribeSample.daily(4, len: 300), book: book, now: now)
        XCTAssertNil(desk.raising.play)
        XCTAssertEqual(desk.finished, 1)
        XCTAssertNotNil(desk.epoch.play)
        drop(desk)
    }
}
