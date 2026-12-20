import Foundation

/// 咕咚那一下（手感層 12-20）：剛落地的那顆把旁邊躺著的擠開一點。
extension JarWorld {
    /// ids 是這一幀落地的那幾顆。離它中心不到「兩顆半徑和的 reach 倍」的都被往外推，
    /// 越近推得越快，最快 speed（pt/秒）。只給速度不搬位置：擠開之後重力會讓它們再靠回來。
    /// 在它下面的不往下推（下面是底或別顆，推了只會多彈一下）；還在掉的不推。
    mutating func squeeze(around ids: [Int], reach: Double, speed: Double) {
        for id in ids {
            guard let center = bodies.first(where: { $0.id == id }) else { continue }
            for index in bodies.indices where bodies[index].id != id && !bodies[index].fresh {
                let body = bodies[index]
                let deltaX = body.x - center.x
                let deltaY = body.y - center.y
                let distance = hypot(deltaX, deltaY)
                let limit = (center.radius + body.radius) * reach
                if distance >= limit || distance <= JarWorld.minTouchGap {
                    continue
                }
                let push = (1 - distance / limit) * speed
                bodies[index].velX += deltaX / distance * push
                if deltaY < 0 {
                    bodies[index].velY += deltaY / distance * push
                }
            }
        }
    }
}
