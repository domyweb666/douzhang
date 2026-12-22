/// 計時中遠遠的人影兩格（換腳；背上一包東西，臉朝右），與有話要問的泡泡。
enum PixelArtTrek {
    static let stride = PixelSprite([
        ".kk",
        ".kk",
        "kkk",
        "kkk",
        "k.k",
    ])

    static let pass = PixelSprite([
        ".kk",
        ".kk",
        "kkk",
        "kkk",
        ".k.",
    ])

    /// 有話要問的泡泡，尖角朝下對著村民的頭
    static let bubble = PixelSprite([
        ".kkkkkkk.",
        "kwwUUUwAk",
        "kwwwwUwAk",
        "kwwwUUwAk",
        "kwwwwwwAk",
        "kwwwUwwAk",
        ".kkkwkkk.",
        "...kwk...",
        "....k....",
    ])

    static let all: [PixelSprite] = [stride, pass, bubble]
}
