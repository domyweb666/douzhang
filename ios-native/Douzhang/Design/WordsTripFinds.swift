import Foundation

/// 二十四樣發現、十一樣紀念物的名字與那句話。鍵是 TripItem.id，跟存檔同一套編號。
extension WordsTrip {
    /// 一樣東西的名字與那句話。
    private struct Entry {
        var name: String
        var line: String

        init(_ name: String, _ line: String) {
            self.name = name
            self.line = line
        }
    }

    static func name(_ find: TripFind) -> String {
        name(.find(find))
    }

    static func name(_ item: TripItem) -> String {
        entries[item.id]?.name ?? ""
    }

    static func line(_ find: TripFind) -> String {
        line(.find(find))
    }

    static func line(_ item: TripItem) -> String {
        entries[item.id]?.line ?? ""
    }

    private static let entries: [String: Entry] = [river, forest, mountain, keeps]
        .reduce(into: [:]) { all, part in
            all.merge(part) { first, _ in first }
        }

    private static let river: [String: Entry] = [
        "river-bare-1": Entry("野莓", "吃了一路，帶回來的只剩半籃。"),
        "river-bare-2": Entry("三條腿的蛙", "牠跳得比四條腿的還遠。"),
        "river-torch-1": Entry("夜光魚", "火把一靠近，整條河都亮起來。"),
        "river-torch-2": Entry("沉船的船頭", "沒有人知道這裡以前有船。"),
        "river-blade-1": Entry("蘆葦笛", "削了七根，只有一根會響。"),
        "river-blade-2": Entry("會夾人的老蟹", "三個人被夾，最後是牠自己跟回來的。"),
        "river-jar-1": Entry("甜水", "同一條河，只有那一段是甜的。"),
        "river-jar-2": Entry("小鯰魚", "本來要煮，後來大家幫牠取了名字。"),
    ]

    private static let forest: [String: Entry] = [
        "forest-bare-1": Entry("會認路的狗", "牠走前面，回頭看他們跟上了沒。"),
        "forest-bare-2": Entry("空鳥巢", "太大了，兩個人才抬得動。"),
        "forest-torch-1": Entry("迷路的旅人", "他看到火就走過來，說已經繞了三天。"),
        "forest-torch-2": Entry("蛾群", "圍著火把飛成一圈，天亮才散。"),
        "forest-blade-1": Entry("老果樹", "砍開藤蔓才看到它，還在結果子。"),
        "forest-blade-2": Entry("藤蔓底下的石門", "推不開，敲三下裡面會回三下。"),
        "forest-jar-1": Entry("蜂蜜", "被叮了十一下，每個人都說值得。"),
        "forest-jar-2": Entry("口渴的小鹿", "喝完水就睡在罐子旁邊。"),
    ]

    private static let mountain: [String: Entry] = [
        "mountain-bare-1": Entry("圓得過頭的石頭", "推了一下午，還是沒人想到要做什麼。"),
        "mountain-bare-2": Entry("一根大羽毛", "比人還高。沒有人想等那隻鳥回來。"),
        "mountain-torch-1": Entry("牆上的手印", "比過了，跟他們的手一樣大。"),
        "mountain-torch-2": Entry("會唱歌的洞", "風吹進去是一個音，人走進去是另一個。"),
        "mountain-blade-1": Entry("藍色的石頭", "敲開外面那層灰的，裡面是天的顏色。"),
        "mountain-blade-2": Entry("冰裡的花", "整塊鑿下來，一路捧著跑回家。"),
        "mountain-jar-1": Entry("山頂的雪", "到家只剩水，他們還是每個人喝了一口。"),
        "mountain-jar-2": Entry("溫泉水", "還沒到家就有人把腳伸進去了。"),
    ]

    private static let keeps: [String: Entry] = [
        "keep-carving": Entry("木刻小像", "刻的是誰，老人笑著不肯說。"),
        "keep-drum": Entry("一面鼓", "第一晚敲太大聲，遠處有人敲回來。"),
        "keep-bone": Entry("刻紋骨片", "一天刻一條，有一天刻歪了。"),
        "keep-chick": Entry("小雞", "只孵出一隻，誰走動牠就跟著誰。"),
        "keep-feather": Entry("鳥羽毛", "蛋放回去的隔天，掉在他們家門口。"),
        "keep-basket": Entry("籃子", "第一個編到天黑，底還是漏的。"),
        "keep-headband": Entry("頭帶", "他只贏了半步，戴著睡了三天。"),
        "keep-cane": Entry("手杖", "上山用了一次，下山說不用扶了。"),
        "keep-seat": Entry("坐石", "太陽曬過很暖，大家搶著坐。"),
        "keep-riverFlag": Entry("河紋旗", "風一吹，上面的河就像在流。"),
        "keep-mountainFlag": Entry("山紋旗", "掛得很高，走遠了也看得到家在哪。"),
    ]
}
