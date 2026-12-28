import SwiftUI

private typealias Art = Tokens.TribeArt

extension TribeBuilt {
    /// 地上這一樣畫哪張圖：照那條線的第幾棟
    var sprite: PixelSprite {
        PixelArt.thing(god, tier: tier)
    }
}

extension PixelFolkPainter {
    /// 不是蓋在地上的那種拜：光點從營火上面往天空飄
    func drawSkySparks(
        _ rises: [Int],
        _ context: inout GraphicsContext,
        stage: PixelStage
    ) {
        let spark = PixelArtSmalls.spark
        let left = (grid.cols - Art.skySparkWide) / 2
        let room = Art.skySparkWide - spark.width
        for (index, rise) in rises.enumerated() {
            let col = left + room * index / max(1, rises.count - 1)
            let lift = Art.skySparkLift + (index % 2) * Art.sparkStep + rise
            stage.stamp(spark, &context, col: col, foot: grid.frontFoot - lift * grid.unit)
        }
    }
}
