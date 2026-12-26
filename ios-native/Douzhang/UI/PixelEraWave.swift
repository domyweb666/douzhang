import Foundation

private typealias Art = Tokens.Era

/// 遮罩的一段：左上角在第幾格（row 從場景最上面往下算，最上面那段可能是負的）、幾格寬、幾格高。
/// 右邊最多多出一格，蓋住寬不夠整除時剩下的那幾個像素。
struct PixelEraSpan: Equatable {
    var row: Int
    var left: Int
    var cols: Int
    var tall = Art.waveBand
}

/// 天地這一格怎麼畫。
enum PixelEraTide: Equatable {
    /// 還沒開始擴散：只畫舊的那張
    case old
    /// 舊的上面疊新的，新的只露出半徑 radius 格以內；rim 有值＝先用亮色塗一個大一點的圈墊在新的下面
    case spreading(radius: Double, rim: Double?)
    /// 蓋滿了：只畫新的那張
    case new
}

/// 從營火往外擴的那一圈：每一段的位置與參差先算好，每一格只算一次半寬，不配置陣列。
struct PixelEraWave: Equatable {
    /// 一段：上緣在第幾格、離中心幾格、邊邊往外或往內差幾格
    struct Band: Equatable {
        var row: Int
        var away: Double
        var rough: Double
    }

    /// 由下往上一段一段
    let bands: [Band]
    /// 圈的中心在第幾格；最後擴到幾格
    let middle: Int
    let reach: Double
    private let cols: Int
    private let unit: Int
    /// 圈的中心在第幾個螢幕像素
    private let heart: Int

    init(grid: PixelFieldGrid) {
        let tall = grid.heightPx / grid.unit
        let lift = Tokens.TribeArt.frontFoot + Art.waveLift
        let high = Art.waveBand * grid.unit
        // 高不夠整除時最上面那一段會多出去一點
        let count = (grid.heightPx + high - 1) / high
        let bands = (0 ..< count).map { (index: Int) -> Band in
            let row = tall - (index + 1) * Art.waveBand
            let luck = PixelDust.noise(index) - 0.5
            return Band(row: row, away: Double(row - (tall - lift)), rough: luck * Art.waveRough)
        }
        self.bands = bands
        middle = grid.cols / 2
        cols = grid.cols
        unit = grid.unit
        heart = grid.heightPx - lift * grid.unit
        // 最遠的角落再加上參差與湊成整段的誤差：擴完的那一格要已經蓋滿
        let side = Double(grid.cols - grid.cols / 2 + 1 + Art.waveBand) + Art.waveRough
        let farthest = bands.map(\.away.magnitude).max() ?? 0
        let corner = (side * side + farthest * farthest).squareRoot()
        reach = max(Art.waveReach * PixelDash.pace(cols: grid.cols), corner)
    }

    /// 第幾秒擴到幾格
    func radius(at past: Double) -> Double {
        let share = PixelTurn.part(past, from: Art.waveAt, over: Art.waveTime)
        return reach * pow(share, Art.wavePower)
    }

    /// 離中心 away 格的地方幾秒被掃到
    func swept(away: Double) -> Double {
        guard away.isFinite else { return Art.waveAt + Art.waveTime }
        let share = min(1, max(0, away.magnitude / reach))
        return Art.waveAt + Art.waveTime * pow(share, 1 / Art.wavePower)
    }

    /// 第 col 格、第 foot 個螢幕像素（跟 PixelFieldGrid.foot 同一種）幾秒被掃到
    func swept(col: Double, foot: Int) -> Double {
        let aside = col - Double(middle)
        let high = Double(foot - heart) / Double(unit)
        return swept(away: (aside * aside + high * high).squareRoot())
    }

    /// 第 index 段在半徑 radius 格時露出哪裡；還沒圈到是 nil
    func span(_ index: Int, radius: Double) -> PixelEraSpan? {
        guard bands.indices.contains(index), radius.isFinite else { return nil }
        let band = bands[index]
        guard band.away.magnitude < radius else { return nil }
        let wide = (radius * radius - band.away * band.away).squareRoot() + band.rough
        // 再大也只到畫面的邊：先夾住才轉整數
        let steps = min(Double(cols + 1), wide) / Double(Art.waveBand)
        let half = Int(steps.rounded()) * Art.waveBand
        let left = max(0, middle - half)
        let right = min(cols + 1, middle + half)
        guard right > left, half > 0 else { return nil }
        return PixelEraSpan(row: band.row, left: left, cols: right - left)
    }
}
