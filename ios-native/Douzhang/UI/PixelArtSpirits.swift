/// 精怪、村民學會的儀式、村民。精怪出沒在村子邊緣；學會之後換成儀式。
enum PixelArtSpirits {
    /// 嘰喳鳥（冒出念頭）：藍色的小胖鳥，張著嘴一直叫
    static let chatter = PixelSprite([
        "............k.",
        "....uuuu...k..",
        "...uuuuuu.....",
        "..uukuuuuoo.k.",
        "..uuuuuuuo....",
        ".Uuuuwwwuu....",
        "UUuuwwwwuu....",
        "UUuuwwwwuu....",
        ".Uuuuwwuuu....",
        "...uuuuuu.....",
        "....o..o......",
        "...oo.oo......",
    ])

    /// 敲門小鬼（有人找）：紫色的小鬼，舉著拳頭要敲門
    static let knocker = PixelSprite([
        "..P......P....",
        "..PP....PP....",
        "..pppppppp....",
        ".pppppppppp...",
        ".ppkppppkpp...",
        ".ppkppppkpp.pp",
        ".ppppwwpppp.pp",
        "..ppppppppPPp.",
        "..pppppppp....",
        "..PppppppP....",
        "...pp..pp.....",
        "..PPP..PPP....",
    ])

    /// 念頭樹洞：大樹上一個洞，念頭寫成紙條塞進去
    static let hollow = PixelSprite([
        ".....llllll.....",
        "...llllllllll...",
        "..llLllllllLll..",
        ".llllllLlllllll.",
        ".lLlllllllLllll.",
        ".lllllLlllllLll.",
        "..llllllllllll..",
        "...LLBBBBBBLL...",
        ".....BbbbbB.....",
        ".....BbnnbB.....",
        "....BbnnnnbB....",
        "....BbnwwnbB....",
        "....BbnnnnbB....",
        "....BbbnnbbB....",
        "...BBbbbbbbBB...",
        "..BBBBBBBBBBBB..",
    ])

    /// 守門人：戴石盔、拿盾和長矛的村民
    static let gatekeeper = PixelSprite([
        "...........g..",
        "..........ggg.",
        "...GGGG....b..",
        "..GGGGGG...b..",
        "..ssssss...b..",
        "..skssks...b..",
        "..ssssss...b..",
        ".rrrrrrrrssb..",
        "GGGGrrrrr..b..",
        "GggGrrrrr..b..",
        "GggGrrrrr..b..",
        "GGGGrrrrr..b..",
        "..BB..BB...b..",
        "..BB..BB...b..",
        ".BBB..BBB..b..",
    ])

    /// 村民：深色頭髮、稻草色的衣服
    static let villager = PixelSprite([
        "..nnnn..",
        ".nnnnnn.",
        ".ssssss.",
        ".skssks.",
        ".ssssss.",
        ".yyyyyy.",
        "syyyyyys",
        ".yyyyyy.",
        ".bb..bb.",
        ".BB..BB.",
    ])

    /// 另一個村民：橘色頭髮、綠色的衣服
    static let farmer = PixelSprite([
        "..oooo..",
        ".oooooo.",
        ".ssssss.",
        ".skssks.",
        ".ssssss.",
        ".llllll.",
        "sllllls.",
        ".llllll.",
        ".bb..bb.",
        ".BB..BB.",
    ])

    static let all = [chatter, knocker, hollow, gatekeeper, villager, farmer]
}
