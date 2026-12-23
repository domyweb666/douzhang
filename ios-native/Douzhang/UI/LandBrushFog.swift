private typealias Land = Tokens.Land

/// 霧：蓋著的格子、還不能去的雲、飄到走過那格邊上的、正在散掉的。
extension LandBrush {
    /// 還蓋著的一格。edge 是走過的隔壁：亮一點，看得出是哪種地形
    mutating func fog(_ index: Int, bio: LandBio, edge: Bool, at origin: LandSpot) {
        fill(edge ? .mist : .deep, LandBox(0, 0, Land.side, Land.side), at: origin)
        puffs(edge ? .mistPuff : .deepPuff, Land.puffs, index: index, at: origin)
        if edge {
            ghost(bio, at: origin)
        }
    }

    /// 還沒做的地區
    mutating func cloud(_ index: Int, at origin: LandSpot) {
        fill(.cloud, LandBox(0, 0, Land.side, Land.side), at: origin)
        puffs(.cloudPuff, Land.cloudPuffs, index: index, at: origin)
    }

    private mutating func puffs(
        _ dye: LandDye,
        _ puffs: LandPuffs,
        index: Int,
        at origin: LandSpot
    ) {
        for turn in 0 ..< puffs.count {
            let x = noise.roll(index, LandSalt.puffX + turn, puffs.room.wide)
            let y = noise.roll(index, LandSalt.puffY + turn, puffs.room.tall)
            for box in puffs.shape {
                fill(dye, LandBox(x + box.x, y + box.y, box.wide, box.tall), at: origin)
            }
        }
    }

    private mutating func ghost(_ bio: LandBio, at origin: LandSpot) {
        switch bio {
        case .forest:
            for spot in Land.ghostTrees {
                stamp(PixelArtScenery.pine, spot, at: origin, flat: .ghost)
            }
        case .mountain:
            stamp(PixelArtPlaces.mountain, Land.peak, at: origin, flat: .ghost)
        case .river:
            for box in Land.ghostRiver {
                fill(.ghost, box, at: origin)
            }
        case .meadow:
            for box in Land.ghostGrass {
                fill(.ghost, box, at: origin)
            }
        }
    }

    /// 隔壁的霧飄過來一點，邊才不會像切的
    mutating func curl(_ index: Int, _ yard: LandYard, at origin: LandSpot) {
        let side = Land.side
        let wide = Land.curlWide
        for (way, isOn) in zip(LandSpot.home.around, yard.mists) where isOn {
            for along in stride(from: 0, to: side, by: wide) {
                let salt = LandSalt.curl + way.x * 2 + way.y
                let depth = 1 + noise.roll(index * 5 + along, salt, Land.curlMost)
                let far = side - depth
                let box = way.x == 0
                    ? LandBox(along, way.y < 0 ? 0 : far, wide, depth)
                    : LandBox(way.x < 0 ? 0 : far, along, depth, wide)
                fill(.mist, box, at: origin)
            }
        }
    }

    /// 霧散到 share 成：一小塊一小塊不見，剩下的蓋在地面與東西上面
    mutating func veil(_ share: Double, spot: LandSpot, bio: LandBio, at origin: LandSpot) {
        let index = LandBrush.index(spot)
        let blank = LandPaper(wide: Land.side, tall: Land.side)
        var cover = LandBrush(paper: blank, inks: inks, noise: noise)
        cover.fog(index, bio: bio, edge: true, at: .home)
        let step = Land.curlWide
        let count = Land.side / step
        for across in 0 ..< count {
            for down in 0 ..< count {
                let salt = LandSalt.veil + across * count + down
                guard noise.share(index, salt) > share else { continue }
                let box = LandBox(across * step, down * step, step, step)
                paper.copy(box, of: cover.paper, x: origin.x + box.x, y: origin.y + box.y)
            }
        }
    }
}
