import SwiftUI

/// 桌面與鎖定畫面小工具的字級與尺寸。擴充編不進 app 的 Tokens.swift（它連著整份資料型別），
/// 字級、間距用 Domy Design System（DomyTokens.swift 兩邊都編）；顏色由 app 從 Tokens 抄進那一包
/// （WidgetPack.inks），這裡只把色碼變回顏色。版面照比較稿（.vibe 的 EE-小工具/gen.py，稿子畫成兩倍）。
enum WidgetTokens {
    // MARK: 字

    /// 「今天」、在做什麼那一行
    static let label = DomyTokens.TypeScale.caption.font
    /// 點陣數字後面的「分」、開始鈕、到點那句
    static let unit = DomyTokens.TypeScale.subheadline.font.weight(.heavy)
    /// 鎖定畫面長的那張中間那一行、上下兩行
    static let lockHead = DomyTokens.TypeScale.headline.font
    static let lockSub = DomyTokens.TypeScale.caption.font
    /// 小工具的格子固定大小，字級放到這裡為止；再大寧可縮小，不要被切掉
    static let largestType = DynamicTypeSize.xLarge
    static let smallestScale = 0.6

    // MARK: 點陣圖

    /// 點陣數字字與字中間空幾格（跟 app 的 Tokens.Pixel.digitGap 同一個數）
    static let digitGap = 2
    /// 鎖定畫面只有單色：營火每個字畫多濃（沒列的不畫）
    static let monoLevels: [Character: Double] = [
        "w": 1,
        "f": 0.95,
        "o": 0.8,
        "r": 0.6,
        "b": 0.55,
        "g": 0.55,
        "B": 0.4,
        "G": 0.4,
    ]

    // MARK: 小的那張（丙：營火）

    static let smallPad = DomyTokens.Space.s3
    static let smallGap: CGFloat = 6
    /// 營火、數字一格幾點
    static let smallFire: CGFloat = 4
    static let smallDigit: CGFloat = 4
    /// 數字與後面那個「分」中間
    static let unitGap = DomyTokens.Space.s1

    // MARK: 中的那張（乙：部落）

    /// 下面那條紙多高、左右留多少、上緣那條線多粗
    static let stripTall: CGFloat = 46
    static let stripPad: CGFloat = 14
    static let stripLine: CGFloat = 2
    static let stripGap = DomyTokens.Space.s3
    static let stripDigit: CGFloat = 2.5
    /// 開始鈕
    static let buttonWide: CGFloat = 96
    static let buttonTall: CGFloat = 26
    /// 進度條多高、外框多粗、最寬多寬
    static let barTall: CGFloat = 9
    static let barLine: CGFloat = 2
    static let barWide: CGFloat = 240
    /// 部落小圖還沒有時自己畫的：地平線在窗的幾成、營火一格幾點、腳離窗底多少
    static let horizonShare = 0.76
    static let bareFire: CGFloat = 3
    static let bareFoot: CGFloat = 6

    // MARK: 鎖定畫面

    /// 圓的：營火與今天的數字一格幾點、專注中那個數字一格幾點、那一圈多粗、從正上方開始走
    static let circleFire: CGFloat = 2
    static let circleDigit: CGFloat = 1.5
    static let circleLeft: CGFloat = 2.5
    static let ringWide: CGFloat = 5
    static let ringStart = Angle.degrees(-90)
    /// 還沒走的那一段、次要的字淡到幾成
    static let faint = 0.3
    static let soft = 0.75
    /// 長的：營火一格幾點、營火與字中間、進度條多高多寬
    static let rectFire: CGFloat = 3
    static let rectGap: CGFloat = 9
    static let rectBar: CGFloat = 5
    static let rectBarWide: CGFloat = 85

    // MARK: 樣本頁照實際大小畫（iPhone 17：小 158、中 338×158、圓 72、長 160×72）

    static let sampleSmall: CGFloat = 158
    static let sampleMedium: CGFloat = 338
    static let sampleCircle: CGFloat = 72
    static let sampleRect: CGFloat = 160
    static let sampleCorner: CGFloat = 22
    /// 鎖定畫面那幾張後面墊的深色（只有樣本頁用：真的鎖定畫面是桌布）
    static let sampleLock = Color(domyLight: 0x26323D, domyDark: 0x26323D)
}

extension WidgetTint {
    /// 跟著深淺模式換
    var color: Color {
        Color(domyLight: light, domyDark: dark)
    }
}

/// 那一包還讀不到時（app 更新後還沒開過、沒有群組權限）先用的字與色碼。
/// 跟 app 從 Words、Tokens 抄出來的一模一樣（WidgetPlanTests 會查），改 Tokens 要一起改這裡。
extension WidgetPack {
    static let blank = WidgetPack(
        card: LiveCard(
            stage: .idle,
            typeId: "",
            name: "專注部落",
            lenText: "",
            kept: 0,
            tint: 0,
            leaf: 0,
            // 還不知道要開哪個標籤：不放開始鈕（跟休息完會自己開始的那種同一條路）
            autoNext: true,
            words: LiveWords(ripe: "到了", resting: "", restDone: "", start: "開始")
        ),
        doing: "",
        today: nil,
        words: WidgetWords(
            appName: "專注部落",
            today: "今天",
            minute: "分",
            left: "剩",
            start: "開始",
            ripe: "到了",
            dot: "・"
        ),
        inks: WidgetInks(
            soil: WidgetTint(light: 0x5B4032, dark: 0x241A14),
            onSoil: WidgetTint(light: 0xF4E9CF, dark: 0xF2E8DA),
            onSoilSub: WidgetTint(light: 0xE6D6AE, dark: 0xC4B59C),
            paper: WidgetTint(light: 0xF4E9CF, dark: 0x2B241D),
            line: WidgetTint(light: 0x2B2329, dark: 0xA8946F),
            ink: WidgetTint(light: 0x2B2329, dark: 0xF2E8DA),
            inkSub: WidgetTint(light: 0x4A4048, dark: 0xC4B59C),
            button: WidgetTint(light: 0x49334F, dark: 0xCDB5D6),
            onButton: WidgetTint(light: 0xFFFFFF, dark: 0x2B1830),
            bar: WidgetTint(light: 0xE0A82E, dark: 0xF2C94C),
            track: WidgetTint(light: 0xE6D6AE, dark: 0x1F1A15),
            sky: WidgetTint(light: 0xF3D9B5, dark: 0x3B2F3A),
            ground: WidgetTint(light: 0xC9A877, dark: 0x5C4A38),
            ridge: WidgetTint(light: 0xB08F60, dark: 0x4A3B2C),
            fire: [
                "k": WidgetTint(light: 0x2B2329, dark: 0x1E181C),
                "w": WidgetTint(light: 0xFFFFFF, dark: 0xE6E2DC),
                "g": WidgetTint(light: 0xB9B2A6, dark: 0x9A948A),
                "G": WidgetTint(light: 0x7F786E, dark: 0x68625A),
                "b": WidgetTint(light: 0xB5824F, dark: 0x966B41),
                "B": WidgetTint(light: 0x7A5231, dark: 0x644327),
                "r": WidgetTint(light: 0xE8542E, dark: 0xC24626),
                "o": WidgetTint(light: 0xF29E38, dark: 0xCB842F),
                "f": WidgetTint(light: 0xFFD95A, dark: 0xF2CC55),
            ]
        )
    )
}
