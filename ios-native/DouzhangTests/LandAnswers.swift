@testable import Douzhang

/// 由 .vibe/update-feel-1220/Z-迷霧地圖/gen_swift.mjs 從原型轉出來，不手改。
/// 九個種子的完整地圖。這裡紅了就是有人改到產生規則：別人走過的地方會換掉，不准改答案，要改回程式。
/// lands：m 草地 r 河邊 f 森林 h 山上。things：# 家 ^ 平地 * 腳印 . 風景 a–x 固定的發現（TripFind.all 的順序）。
/// rolls：每一格的 roll 乘上第幾格（1 起）加總。
struct LandAnswer {
    var seed: UInt32
    var lands: [String]
    var things: [String]
    var rolls: Int

    static let all = small + large
}

extension LandAnswer {
    private static let small: [LandAnswer] = [
        LandAnswer(
            seed: 0,
            lands: [
                "mmmmmmmmmmm",
                "hhhhmmmfffm",
                "hhhhhmfffff",
                "hhhhhffffff",
                "hhhhhhfffff",
                "hhhhhmfffff",
                "mhhrrrrfmmm",
                "mmrrrrrrmmm",
                "mrrrrrrmmmm",
                "mmrrrrrrmmm",
                "mmrrrrrmmmm",
            ],
            things: [
                ".*....*....",
                "...*...o.*.",
                "....^.***.*",
                "..**.n.....",
                ".^..v......",
                "..q.*#j**.*",
                ".x.e..*k*.^",
                "*....b.*...",
                "*.**f**.*..",
                "..*.*.**..*",
                ".*.*.^..*..",
            ],
            rolls: 3_844_017
        ),
        LandAnswer(
            seed: 1,
            lands: [
                "mmmmffffmmm",
                "mmmffffffmm",
                "mmmmfffffmm",
                "mhhhfffffmm",
                "hhhhhffffmm",
                "hhhhhmrrrmm",
                "hhhhhrrrrrm",
                "hhhhhrrrrrm",
                "hhhhrrrrrrm",
                "mmmmmrrrrrm",
                "mmmmmmrrrmm",
            ],
            things: [
                "...**....*.",
                "*^*......**",
                ".**..*o^n*.",
                "...q.**.*..",
                "..x**j.k*..",
                "*.^v.#...*.",
                ".*....e.*..",
                ".**.*f*.*..",
                "**...*^*b..",
                "........***",
                "*.**..*.*.*",
            ],
            rolls: 3_673_622
        ),
        LandAnswer(
            seed: 7,
            lands: [
                "mmhhhhmmmmm",
                "mmhhhhhmmmm",
                "mhhhhhhrmmm",
                "mmhhhhhrrrr",
                "mmhhhhrrrrr",
                "mmmmhmrrrrr",
                "mmmfffrrrrr",
                "mffffffrrrr",
                "mmffffffmrm",
                "mffffffmmmm",
                "mmfffffmmmm",
            ],
            things: [
                "*.****...*.",
                "**v*...*..*",
                "**.*...^.**",
                "...*q*x****",
                "*..*.***b*.",
                "*^..*#*f*.e",
                ".*...j*.*.*",
                ".n...*..*.*",
                "...*.k.^*..",
                "*..**...**.",
                "*.^.*o.*.*.",
            ],
            rolls: 3_661_550
        ),
        LandAnswer(
            seed: 42,
            lands: [
                "mmhhmmmmmmm",
                "hhhhhhmrrrr",
                "mhhhhhrrrrr",
                "hhhhhhrrrrr",
                "mhhhhhrrrrr",
                "mhhhhmrrrrr",
                "mmmffffrrmm",
                "mmmffffffmm",
                "mmmfffffmmm",
                "mmmfffffmmm",
                "mmmmffffmmm",
            ],
            things: [
                "..*.*...*..",
                "..*.***.^*.",
                "^..x.q...**",
                "..*.***f**.",
                "*.*.v.*..**",
                "*....#*b**e",
                "**.o.j..***",
                ".*..^......",
                "*..*..k*...",
                ".*...n.*.**",
                ".......*.*^",
            ],
            rolls: 3_317_302
        ),
        LandAnswer(
            seed: 1000,
            lands: [
                "mmrrrrrmmmm",
                "mmrrrrrmmmm",
                "mrrrrrrrffm",
                "mmrrrrrffff",
                "mmmrrrfffff",
                "mmmmhmfffff",
                "mmhhhhfffff",
                "mmhhhhhffff",
                "mhhhhhhmmmm",
                "mhhhhhhmmmm",
                "mmmhhhhmmmm",
            ],
            things: [
                "*.****..*..",
                "*.*....**^*",
                "..**...*n..",
                "..e***b***.",
                "...f...**..",
                ".^*.*#j.*..",
                "**x..***k.*",
                "..*.*..o..*",
                "*..*q.v..*.",
                ".*^.**.^..*",
                ".*.*...**..",
            ],
            rolls: 3_917_808
        ),
    ]
}

extension LandAnswer {
    private static let large: [LandAnswer] = [
        LandAnswer(
            seed: 65535,
            lands: [
                "mhhhhhmmmmm",
                "mhhhhhhmrmm",
                "mhhhhhhrrrr",
                "mhhhhhrrrrr",
                "mhhhhhrrrrr",
                "mmmhhmrrrrr",
                "mfffffrrrrr",
                "mffffffmrrm",
                "mffffffmmmm",
                "mfffffmmmmm",
                "mmffffmmmmm",
            ],
            things: [
                "*^**.*.**..",
                "....*.^...*",
                "*.**x..*..^",
                ".v.*.*f.e..",
                "*.*..**.*.*",
                "*..q*#**.b.",
                "....*j.*..*",
                "..n...***.*",
                "**..o.k^*..",
                "....*....*.",
                ".**..*.*.**",
            ],
            rolls: 3_831_396
        ),
        LandAnswer(
            seed: 123_456_789,
            lands: [
                "mmmmhhhhmmm",
                "mmmhhhhhhhm",
                "mmmmhhhhhhm",
                "mmmmhhhhhmm",
                "mffmfhhhhmm",
                "mffffmhrrrr",
                "fffffrrrrrr",
                "fffffmrrrrr",
                "fffffmrrrrr",
                "mfffmmrrrrm",
                "mmmmmmmmmmm",
            ],
            things: [
                "...*...**.*",
                "*..*.x.v.*^",
                ".*****..*..",
                "**.*.*q***.",
                ".^****.....",
                ".n**j#.*b..",
                "..*.......*",
                "*..k.**e***",
                "*.^*o**^*f.",
                "*.*.**..**.",
                "**.....**..",
            ],
            rolls: 3_321_895
        ),
        LandAnswer(
            seed: 2_147_483_648,
            lands: [
                "mmmmfffffmm",
                "mmmmfffffmm",
                "mmmfffffffm",
                "mmmmfffffmm",
                "hhhhhfffmmm",
                "hhhhhmmrrmm",
                "hhhhhrrrrrm",
                "hhhhhrrrrrm",
                "hhhhrrrrrrm",
                "mhmmrrrrrrm",
                "mmmmmmrrrmm",
            ],
            things: [
                "****..*^*..",
                "*....*..*.*",
                ".*.*.o***..",
                ".**.k*n.*^.",
                ".v.*.j*.*.*",
                "..*..#.*.**",
                ".x^q..b....",
                ".***.f.**.*",
                "***.*.e*.**",
                ".**..*****.",
                ".**..**^...",
            ],
            rolls: 3_611_435
        ),
        LandAnswer(
            seed: 4_294_967_295,
            lands: [
                "mmmmmffffmm",
                "mmmmffffffm",
                "mrrrffffffm",
                "rrrrrfffffm",
                "rrrrrfffffm",
                "rrrrrmmfmmm",
                "rrrrrhhhmmm",
                "mmmmhhhhhmm",
                "mmmhhhhhhhm",
                "mmmmhhhhhmm",
                "mmmmhhhhhmm",
            ],
            things: [
                "**.*.***..*",
                "...**..*.*.",
                "...*o..^..*",
                "*.*....**..",
                "f.***j*.k.*",
                "**.b*#.n.*.",
                "..*.e*.*.*.",
                "^.*...x*..^",
                ".**.**..v.*",
                "*.**.q***..",
                ".*.**..*^..",
            ],
            rolls: 3_634_756
        ),
    ]
}
