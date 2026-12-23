import Foundation

/// 由 .vibe/update-feel-1220/Z-迷霧地圖/gen_swift.mjs 從原型轉出來，不手改。
/// 湊出來的二十八樣：名字、那句話、湊成之前村民的提示。
extension WordsMix {
    struct Entry {
        var name: String
        var line: String
        var hint: String
    }

    static let entries: [MixKind: Entry] = [
        .jam: Entry(
            name: "焦掉的果醬",
            line: "煮焦一半，另一半搶光了。",
            hint: "野莓放到明天就爛了，要不要弄熱？"
        ),
        .chick: Entry(
            name: "一隻小雞",
            line: "巢底卡著一顆蛋，暖了一晚就破了。",
            hint: "鳥巢摸起來冰冰的，好可憐。"
        ),
        .wheel: Entry(
            name: "石輪",
            line: "中間鑿個洞，終於有人想到要做什麼了。",
            hint: "那顆圓石頭，中間要是有個洞呢？"
        ),
        .bone: Entry(
            name: "刻紋骨片",
            line: "石頭滾下山，狗追下去，挖回來一根骨頭。",
            hint: "狗整天想追東西，誰來滾一個給牠？"
        ),
        .boat: Entry(
            name: "補好的小船",
            line: "補了三個洞，還剩一個，有人負責舀水。",
            hint: "船頭還很硬，削一削說不定能浮。"
        ),
        .lantern: Entry(
            name: "魚燈",
            line: "牠在罐子裡游，影子在每個人臉上跑。",
            hint: "夜光魚要是能提著走就好了。"
        ),
        .headband: Entry(
            name: "剪得很直的頭帶",
            line: "刀割歪了，老蟹看不下去，自己剪了一條。",
            hint: "老蟹一直盯著那把刀，好像不服氣。"
        ),
        .guest: Entry(
            name: "不走的旅人",
            line: "他坐下來烤火，烤到天亮，說不走了。",
            hint: "那個旅人手好冰。"
        ),
        .tablet: Entry(
            name: "旅人的地圖",
            line: "狗帶他走了一圈，他想起來了，畫了三個地方。",
            hint: "旅人忘了路，誰的鼻子比較好？"
        ),
        .doorChild: Entry(
            name: "門後的小孩",
            line: "笛子吹完門就開了。一直在裡面敲的是牠。",
            hint: "石門只回敲門聲，換一種聲音試試？"
        ),
        .drum: Entry(
            name: "一面鼓",
            line: "洞唱低的，笛子吹高的，有人受不了，做了鼓來打拍子。",
            hint: "山洞自己唱好寂寞，誰去陪它？"
        ),
        .stumps: Entry(
            name: "三拍子的木樁",
            line: "蛙跳三下停一下，大家學會了第一支舞。",
            hint: "鼓一響，池子邊有誰在跟著跳。"
        ),
        .seat: Entry(
            name: "被佔走的坐石",
            line: "牠泡了一下午，那塊石頭現在是牠的。",
            hint: "三條腿的走路很累，想泡一泡。"
        ),
        .well: Entry(
            name: "不會乾的井",
            line: "牠在甜水裡繞一圈，水就沒停過。",
            hint: "小鯰魚嫌罐子裡的水不好喝。"
        ),
        .market: Entry(
            name: "甜水攤",
            line: "隔壁山頭的人也來排隊，有人排了兩次。",
            hint: "蜂蜜太稠了，直接吃會黏住。"
        ),
        .bigChick: Entry(
            name: "巨鳥的小孩",
            line: "羽毛放進巢裡，隔天多了一隻。沒有人看到牠怎麼來的。",
            hint: "這麼大的巢，配得上哪隻鳥的羽毛？"
        ),
        .mural: Entry(
            name: "藍色的牆",
            line: "石頭磨成粉，舊手印旁邊多了七個新的。",
            hint: "牆上那隻手，旁邊還空著，缺點顏色。"
        ),
        .fountain: Entry(
            name: "剛好不燙的池子",
            line: "雪倒進去，大家泡到手指都皺了。",
            hint: "溫泉太燙了，誰有冰的？"
        ),
        .field: Entry(
            name: "紅花田",
            line: "冰化了花沒謝，旁邊還冒出新的芽。",
            hint: "冰裡那朵花，一直凍著也不是辦法。"
        ),
        .carving: Entry(
            name: "木刻小像",
            line: "掉下來的枝子捨不得燒，刻成了種樹的人。",
            hint: "老果樹掉了一根枝子，形狀好像人。"
        ),
        .stable: Entry(
            name: "鹿棚",
            line: "小鹿每天來等果子掉，後來帶了朋友。",
            hint: "果子掉滿地，誰的個子剛好吃得到？"
        ),
        .sunstone: Entry(
            name: "太陽石",
            line: "蛾群飛進洞裡，全部停在一塊會發亮的石頭上。",
            hint: "蛾往山洞那邊飛，裡面有光嗎？"
        ),
        .pen: Entry(
            name: "藍色的筆",
            line: "羽毛沾了藍，畫第一筆的人手在抖。",
            hint: "這根羽毛好像可以拿來畫。"
        ),
        .armillary: Entry(
            name: "會轉的太陽",
            line: "太陽石裝上輪子，自己慢慢轉，指著還沒去過的地方。",
            hint: "輪子上面要是放一個會發亮的？"
        ),
        .knots: Entry(
            name: "門後的口訣",
            line: "牠吃完蜂蜜，把門後面的字全背出來，大家打成結記著。",
            hint: "門後的小孩一直舔手指，牠想吃甜的。"
        ),
        .scriptorium: Entry(
            name: "說書的屋子",
            line: "口訣配上畫，看懂一半，剩下一半用編的。",
            hint: "牆上的畫，好像跟門後的口訣是同一件事。"
        ),
        .watchtower: Entry(
            name: "燈塔",
            line: "船晚上也划出去了，家裡的人就蓋了一座亮的。",
            hint: "小船天黑就不敢划了。"
        ),
        .basket: Entry(
            name: "空的籃子",
            line: "果醬放在地上一下下而已。狗說不是牠。",
            hint: "狗一直看著那鍋果醬。"
        ),
    ]
}
