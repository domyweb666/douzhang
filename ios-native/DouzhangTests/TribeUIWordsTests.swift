@testable import Douzhang
import XCTest

/// 部落畫面上的字（WordsTribeUI）：收下一顆、點地、半頁三種內容、動作之後那句話、讀屏。
/// 物資與建築的名字是 WordsTribe 的事，這裡帶進來拼，只查句子怎麼組。
final class TribeUIWordsTests: XCTestCase {
    private let stone = WordsTribe.goodsName(.stone)
    private let axe = WordsTribe.thingName(.forge, tier: 1)
    private let pile = WordsTribe.thingName(.forge, tier: 0)

    private func built(tier: Int = 1, paid: Int = 120, cost: Int = 300) -> TribeBuilt {
        TribeBuilt(
            typeId: "t2",
            god: .forge,
            goods: .stone,
            tagName: "工作",
            color: .pink,
            tier: tier,
            paid: paid,
            cost: cost,
            canGive: min(120, cost - paid),
            laterFirst: false
        )
    }

    private func gain(_ amount: Int, isFirst: Bool = false, era: TribeEra? = nil) -> TribeGain {
        TribeGain(
            key: "k1",
            time: 0,
            typeId: "t2",
            goods: .stone,
            tagName: "工作",
            color: .pink,
            minutes: 25,
            amount: amount,
            isFirst: isFirst,
            era: era
        )
    }

    private func offer(tier: Int, cost: Int) -> TribeOffer {
        TribeOffer(
            item: GroveItem(god: .forge, tier: tier),
            typeId: "t2",
            god: .forge,
            goods: .stone,
            tagName: "工作",
            color: .pink,
            tier: tier,
            cost: cost,
            balance: 120,
            canStart: true
        )
    }

    private func done(_ deed: TribeDeed, _ thing: TribeBuilt, moved: Int) -> TribeDone {
        TribeDone(deed: deed, plot: 0, built: thing, moved: moved, finished: thing.isDone)
    }

    private func stock(balance: Int) -> TribeStock {
        TribeStock(
            id: "t2",
            god: .forge,
            goods: .stone,
            tagName: "工作",
            color: .pink,
            earned: 420,
            spent: 420 - balance,
            balance: balance
        )
    }

    func test收下一顆的三種說法() {
        XCTAssertEqual(WordsTribeUI.gain(gain(25)), "\(stone) +25，進倉庫了")
        XCTAssertEqual(WordsTribeUI.gain(gain(25, isFirst: true)), "部落點起了營火。\(stone) +25")
        XCTAssertEqual(WordsTribeUI.gain(gain(0)), "工作 25 分，今天的物資領完了")
    }

    func test到了新時代接在後面當第二句() {
        XCTAssertEqual(WordsTribeUI.eraOpened(.farming), "進了農耕時代，多開了一排地")
        XCTAssertEqual(
            WordsTribeUI.gainFull(gain(25, era: .farming)),
            "\(stone) +25，進倉庫了。進了農耕時代，多開了一排地"
        )
        XCTAssertEqual(WordsTribeUI.gainFull(gain(25)), WordsTribeUI.gain(gain(25)))
    }

    func test還沒開的排講還差多久而且不寫零分() {
        XCTAssertEqual(
            WordsTribeUI.rowLocked(.farming, hours: 3.5),
            "農耕時代才會開墾到這裡，還差 3 小時 30 分"
        )
        XCTAssertEqual(WordsTribeUI.rowLocked(.bronze, hours: 0), "青銅時代才會開墾到這裡，還差 1 分")
    }

    func test空地選單的字() {
        let house = offer(tier: 1, cost: 300)
        let small = offer(tier: 0, cost: 50)
        // 一棵樹（LL 規格 1.5、4.2）：不分標籤、兩種一次付清，沒有「先送一部分」
        var two = house
        two.need = [.stone: 240, .grain: 160]
        two.lack = [.grain: 32]
        XCTAssertEqual(WordsTribeUI.offerName(house), axe)
        XCTAssertEqual(WordsTribeUI.offerCost(two), "穀子 160 份、\(stone) 240 份")
        XCTAssertEqual(WordsTribeUI.offerLack(two), "還差穀子 32 份")
        XCTAssertEqual(WordsTribeUI.nextSpoken(two), "下一樣，\(axe)，還差穀子 32 份，看樹")
        XCTAssertEqual(WordsTribeUI.offerCost(small), "\(stone) 50 份")
        XCTAssertEqual(WordsTribeUI.have(120), "你有 120")
        XCTAssertEqual(WordsTribeUI.offerSpoken(small), "\(pile)，\(stone) 50 份")
        XCTAssertEqual(
            WordsTribeUI.menuShort,
            "倉庫裡的物資還不夠。小東西要 \(TribeRule.smallCost) 份。"
        )
        XCTAssertEqual(WordsTribeUI.menuAll, "去科技樹看全部")
    }

    func test工地的字() {
        let site = built()
        XCTAssertEqual(WordsTribeUI.thingTitle(site), axe)
        XCTAssertEqual(WordsTribeUI.amount(site), "\(stone) 120／300")
        XCTAssertEqual(WordsTribeUI.give(site), "送 120 份\(stone)過去")
        XCTAssertEqual(WordsTribeUI.giveNone(site), "\(stone)用完了，去科技樹釘這一樣")
        var custom = site
        custom.typeId = "t1797000000000"
        XCTAssertEqual(WordsTribeUI.giveNone(custom), "\(stone)用完了，還差 180 份")
        let small = built(tier: 0, paid: 20, cost: 50)
        XCTAssertEqual(WordsTribeUI.giveNone(small), "\(stone)用完了，還差 30 份")
        XCTAssertEqual(WordsTribeUI.drop(site), "不蓋了，120 份全部退回")
        XCTAssertEqual(WordsTribeUI.drop(built(paid: 0)), "不蓋了")
    }

    func test蓋好的字() {
        let house = built(paid: 300)
        XCTAssertEqual(WordsTribeUI.madeOf(house), "300 份\(stone)蓋的。")
        XCTAssertEqual(WordsTribeUI.godLine(.forge), "\(WordsTribe.godName(.forge))管這一棟。")
        XCTAssertEqual(WordsTribeUI.tearDown(house), "拆掉，300 份全部退回")
        let small = built(tier: 0, paid: 50, cost: 50)
        XCTAssertEqual(WordsTribeUI.madeOf(small), "50 份\(stone)蓋的。")
        // 一棵樹（LL 規格 1.5）：一樣只有一座，標題不帶標籤名；兩種物資照物資的順序各寫幾份
        XCTAssertEqual(WordsTribeUI.thingTitle(house), axe)
        var two = built(paid: 400, cost: 400)
        two.parts = [.stone: 240, .grain: 160]
        XCTAssertEqual(WordsTribeUI.madeOf(two), "160 份穀子、240 份\(stone)蓋的。")
    }

    func test動作之後的四種說法() {
        let small = built(tier: 0, paid: 50, cost: 50)
        XCTAssertEqual(WordsTribeUI.built(done(.started, small, moved: 50)), "\(pile)蓋好了")
        XCTAssertEqual(
            WordsTribeUI.built(done(.started, small, moved: 50), row: 3),
            "\(pile)蓋好了，第 3 排開了"
        )
        XCTAssertEqual(
            WordsTribeUI.begun(done(.started, built(), moved: 120)),
            "\(axe)動工了，先送了 120 份"
        )
        XCTAssertEqual(
            WordsTribeUI.raised(done(.gave, built(paid: 240), moved: 120)),
            "送了 120 份，\(axe)又高了一點"
        )
        XCTAssertEqual(
            WordsTribeUI.refunded(done(.cleared, built(paid: 300), moved: 300)),
            "300 份\(stone)退回倉庫"
        )
        XCTAssertEqual(WordsTribeUI.refunded(done(.cleared, built(paid: 0), moved: 0)), "\(axe)拿掉了")
    }

    func test一塊地念什麼四種() {
        XCTAssertEqual(WordsTribeUI.plotSpoken(.empty, index: 2), "空地，第 1 排第 3 塊")
        XCTAssertEqual(WordsTribeUI.plotSpoken(.empty, index: 11), "空地，第 2 排第 6 塊")
        XCTAssertEqual(
            WordsTribeUI.plotSpoken(.site(built()), index: 1),
            "\(axe)，蓋到一半，\(stone) 120／300"
        )
        let small = built(tier: 0, paid: 50, cost: 50)
        XCTAssertEqual(WordsTribeUI.plotSpoken(.done(small), index: 7), pile)
        XCTAssertEqual(WordsTribeUI.plotSpoken(.locked(.farming), index: 12), "第 3 排，農耕時代才會開墾")
    }

    func test物資列與時代鈕念什麼() {
        XCTAssertEqual(WordsTribeUI.stockChip(stock(balance: 120)), "\(stone) 120")
        XCTAssertEqual(WordsTribeUI.stockSpoken(stock(balance: 120)), "\(stone) 120 份，工作")
        XCTAssertEqual(WordsTribeUI.stockSpoken(stock(balance: 0)), "\(stone)用完了，工作")
        XCTAssertEqual(WordsTribeUI.eraChipSpoken(.stone), "日記，石器時代")
    }

    func test字裡沒有村子也沒有不准用的詞() {
        let site = built()
        let lines = [
            WordsTribeUI.title,
            WordsTribeUI.goTribe,
            WordsTribeUI.needFire,
            WordsTribeUI.menuShort,
            WordsTribeUI.menuAll,
            WordsTribeUI.historyEmpty,
            WordsTribeUI.gainFull(gain(25, isFirst: true, era: .farming)),
            WordsTribeUI.gain(gain(0)),
            WordsTribeUI.rowLocked(.farming, hours: 3),
            WordsTribeUI.offerSpoken(offer(tier: 1, cost: 300)),
            WordsTribeUI.giveNone(site),
            WordsTribeUI.drop(site),
            WordsTribeUI.madeOf(site),
            WordsTribeUI.refunded(done(.cleared, site, moved: 120)),
            WordsTribeUI.plotSpoken(.locked(.bronze), index: 18),
            WordsTribeUI.stockSpoken(stock(balance: 0)),
        ]
        XCTAssertEqual(WordsTribeUI.title, "部落")
        for line in lines {
            XCTAssertFalse(line.isEmpty)
            for banned in ["村子", "解鎖", "開啟", "旅程", " 0 份"] {
                XCTAssertFalse(line.contains(banned), "\(line) 裡有 \(banned)")
            }
        }
    }
}

/// 科技樹接上部落的字：技術多給的、要先學會、選地、搬家。
extension TribeUIWordsTests {
    func test技術多給的寫在括號裡() {
        var got = gain(38)
        got.bonus = 13
        XCTAssertEqual(WordsTribeUI.gain(got), "\(stone) +38（多的 13 份是房子給的）")
        got.isFirst = true
        XCTAssertEqual(WordsTribeUI.gain(got), "部落點起了營火。\(stone) +38")
    }

    func test要先學會選地與搬家的字() {
        var house = offer(tier: 1, cost: 300)
        house.lack = [.stone: 40]
        XCTAssertEqual(WordsTribeUI.plantBar(axe), "點一塊空地，蓋\(axe)")
        XCTAssertEqual(WordsTribeUI.moveBar(axe), "點一塊空地，把\(axe)搬過去")
        XCTAssertEqual(WordsTribeUI.plantShort(house), "\(axe)還差\(stone) 40 份")
        let house300 = built(paid: 300)
        let moved = TribeDone(deed: .moved, plot: 1, built: house300, moved: 0, finished: false)
        XCTAssertEqual(WordsTribeUI.moved(moved), "\(axe)搬過去了")
    }

    func test新的字沒有催的也沒有紅字的說法() {
        let lines = [
            WordsTribeUI.seeTree, WordsTribeUI.toTree, WordsTribeUI.moveHouse,
            WordsTribeUI.rooted, WordsTribeUI.plantCancel,
        ]
        for line in lines {
            XCTAssertFalse(line.isEmpty)
            for banned in ["解鎖", "開啟", "旅程", "連續", "快", "！"] {
                XCTAssertFalse(line.contains(banned), "\(line) 裡有 \(banned)")
            }
        }
    }
}
