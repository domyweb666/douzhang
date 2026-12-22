/// 精怪、村民學會的儀式、頭兩種村民。精怪出沒在村子邊緣，走的時候兩格輪流；學會之後換成儀式。
enum PixelArtSpirits {
    /// 嘰喳鳥（冒出念頭）：藍色的小胖鳥，張著嘴一直叫
    static let chatter = PixelSprite([
        "....kkkkk.....",
        "...kuuuuuk....",
        "..kuwuuuuuk.k.",
        "..kuuuuwkuoo..",
        ".kkuuuuuuuk..k",
        "kUUkuuuuuuoo..",
        "kUUUkwwwwuk...",
        "kUUUkwwwwuk.k.",
        ".kUUkwwwwuk...",
        "..kkuuwwuuk...",
        "...kkkkkkk....",
        "....oo.oo.....",
    ])

    /// 另一格：翅膀拍上去、嘴閉起來
    static let chatterAlt = PixelSprite([
        "....kkkkk.....",
        "kk.kuuuuuk....",
        "kUkuwuuuuuk...",
        "kUUkuuuwkuk...",
        ".kUUuuuuuuooo.",
        "..kkuuuuuuk...",
        "..kuuwwwwuk...",
        "..kuuwwwwuk...",
        "..kuuwwwwuk...",
        "..kkuuwwuuk...",
        "...kkkkkkk....",
        "....oo.oo.....",
    ])

    /// 敲門小鬼（有人找）：紫色的小鬼，舉著拳頭要敲門
    static let knocker = PixelSprite([
        ".k.......k....",
        "kPk.....kPk...",
        "kPPkkkkkPPk.kk",
        "kpppppppppkppk",
        "kpwkpppwkpkppk",
        "kpwkpppwkpkPk.",
        "kpppkkkpppPPk.",
        ".kppwwwpppPk..",
        ".kpppppppPk...",
        ".kPppppPPPk...",
        "..kpk.kPk.....",
        ".kkkk.kkkk....",
    ])

    /// 另一格：拳頭敲出去
    static let knockerAlt = PixelSprite([
        ".k.......k....",
        "kPk.....kPk...",
        "kPPkkkkkPPk...",
        "kpppppppppk...",
        "kpwkpppwkpk.k.",
        "kpwkpppwkpkkk.",
        "kpppkkkppppppk",
        ".kppwwwpppkkk.",
        ".kpppppppPk.k.",
        ".kPppppPPPk...",
        "..kpk.kPk.....",
        ".kkkk.kkkk....",
    ])

    /// 念頭樹洞：大樹上一個洞，念頭寫成紙條塞進去
    static let hollow = PixelSprite([
        ".....kkkkkk.....",
        "...kkllllllkk...",
        "..kllyllllllLk..",
        ".klllLllllllLLk.",
        ".kllllllLlllLLk.",
        "kllLllllllLlLLLk",
        "klllllLllllLLLLk",
        ".kLllLLLLlLLLLk.",
        "..kkLLkkkkLLkk..",
        "....kkbbbBkk....",
        "....kbbkkbBk....",
        "....kbknnkBk....",
        "....kbknwkBk....",
        "....kbknnkBk....",
        "...kbbbkkbBBk...",
        "..kkBbbbBBBBkk..",
    ])

    /// 守門人：戴石盔、拿盾和長矛的村民
    static let gatekeeper = PixelSprite([
        "...........g..",
        "..kkkkkk..gGg.",
        ".kggggGGk.kGk.",
        ".kgGGGGGk..b..",
        ".kssssSSk..b..",
        ".kskssksk..b..",
        "..kssSSk...b..",
        "kkkkrrrRkksb..",
        "kGGGkrrRRk.b..",
        "kgaGkrrRRk.b..",
        "kggGkrrRRk.b..",
        "kGGGkrrRRk.b..",
        "..kkBB.BBk.b..",
        "...kBB.BBk.b..",
        "...kkk.kkk.b..",
    ])

    /// 村民：深色頭髮、稻草色的衣服、皮腰帶
    static let villager = PixelSprite([
        ".kkkkkk.",
        "knhhnnnk",
        "knssssnk",
        "kskssksk",
        ".kssSSk.",
        "kyyyyyYk",
        "sBBBBBBS",
        ".kyyyYk.",
        ".bB..bB.",
        ".kk..kk.",
    ])

    /// 農夫：戴草帽、橘色頭髮、綠色的衣服
    static let farmer = PixelSprite([
        "..YyyY..",
        "YyyyyyyY",
        "kossssok",
        "kskssksk",
        ".kssSSk.",
        "kllllLLk",
        "slllllLS",
        ".kllLLk.",
        ".bB..bB.",
        ".kk..kk.",
    ])

    static let all = [
        chatter, chatterAlt, knocker, knockerAlt, hollow, gatekeeper, villager, farmer,
    ]
}
