/// 「夜裡的營火」那組固定的顏色，只有色碼：鎖定畫面的卡片（LiveTokens）與錶（WatchTokens）讀同一份。
/// 每個是做什麼用的寫在 LiveTokens。
enum NightInks {
    static let night: UInt32 = 0x1C1722
    static let ink: UInt32 = 0xF2E8DA
    static let inkSub: UInt32 = 0xC4B59C
    static let line: UInt32 = 0xA8946F
    static let gold: UInt32 = 0xF2C94C
    static let goldLit: UInt32 = 0xFFE28A
    static let onGold: UInt32 = 0x2B1830
    static let track: UInt32 = 0x3D3149
    static let ground: UInt32 = 0x2A2233

    /// 營火與村民每個字的顏色
    static let camp: [Character: UInt32] = [
        "k": 0x2B2329,
        "w": 0xFFFFFF,
        "g": 0xB9B2A6,
        "G": 0x7F786E,
        "b": 0xB5824F,
        "B": 0x7A5231,
        "y": 0xE8C96A,
        "Y": 0xC39A3E,
        "l": 0x8CC25A,
        "L": 0x4E8B3A,
        "r": 0xE8542E,
        "o": 0xF29E38,
        "f": 0xFFD95A,
        "s": 0xF2C9A0,
        "S": 0xD9A87C,
        "n": 0x4A3A2C,
        "h": 0x6B4A32,
    ]
}
