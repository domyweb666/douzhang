import Foundation

/// 手機這邊的規則：傳什麼給錶、錶想做的那件事做不做。純函式；跟系統打交道在 App/WristLink。
enum WristPlan {
    /// 現在的狀態縮成錶要的那一小份。state 是過期的休息已經收掉的（AppModel.settled）。
    /// tint 是標籤的色碼、lenText 是下一趟多長的字，由殼給（顏色碼在 Tokens、只改一趟的長度在 AppModel）。
    static func card(
        _ state: AppState,
        hasFull: Bool,
        tint: (TagType) -> UInt32,
        lenText: (TagType) -> String
    ) -> WristCard {
        guard hasFull else { return .locked }
        func draw(_ type: TagType) -> WristTag {
            WristTag(id: type.id, name: type.name, lenText: lenText(type), tint: tint(type))
        }
        var card = WristCard(hasFull: true)
        card.tags = state.settings.types.map(draw)
        if let run = state.focusRun {
            card.stage = .focus
            card.tag = draw(Machine.typeOf(state, run.typeId))
            card.span = WristSpan(startAt: run.startedAt, endAt: run.endAt)
        } else if let run = state.restRun {
            card.stage = .rest
            card.tag = draw(Machine.liveType(state, run.typeId))
            card.span = WristSpan(startAt: run.restStart, endAt: run.endAt)
            card.next = nextRun(state, after: run)
        } else {
            card.tag = draw(Machine.liveType(state, state.settings.typeId))
        }
        return card
    }

    /// 休息完自己開始的下一趟：跟 Machine.settle 會開的那一趟同一個算法，直接問它。
    private static func nextRun(_ state: AppState, after rest: RestRun) -> WristSpan? {
        guard state.settings.autoNext, let endAt = rest.endAt else { return nil }
        let later = Machine.settle(state, now: endAt + Params.autoNextDelayMs)
        return later.focusRun.map { WristSpan(startAt: $0.startedAt, endAt: $0.endAt) }
    }

    /// 手機現在是哪一段，用跟錶同一個算法記號。
    static func mark(_ state: AppState, now: Millis) -> String {
        let card = card(state, hasFull: true, tint: { _ in 0 }, lenText: { _ in "" })
        return WristFace.now(card, at: now).mark
    }
}

/// 錶送來的一件事該怎麼辦。
enum WristVerdict: Equatable {
    /// 做：開始這個標籤、收下、回來了
    case start(tagId: String), keep, back
    /// 不用做事，回最新的那一份：只是來看，或這一下已經做過了
    case nothing
    case refuse(WristNo)
}

/// 判斷要知道的手機這邊的事。
struct WristDesk {
    /// 過期的休息已經收掉的狀態
    var state: AppState
    var now: Millis
    var full: FullStatus
    /// 狀態檔讀不懂：這時開始的存不進去，不接
    var isUnreadable = false
    /// 做過的那幾下的編號
    var done: [String] = []

    func verdict(_ wish: WristWish) -> WristVerdict {
        if done.contains(wish.id) {
            return .nothing
        }
        switch full {
        case .unknown: return .refuse(.checking)
        case .notOwned: return wish.move == .look ? .nothing : .refuse(.noFull)
        case .owned: break
        }
        if wish.move == .look {
            return .nothing
        }
        if isUnreadable {
            return .refuse(.trouble)
        }
        if abs(now - wish.pressedAt) >= WristLimit.waitMs {
            return .refuse(.late)
        }
        return WristPlan.mark(state, now: now) == wish.seen ? fits(wish) : .refuse(.changed)
    }

    /// 段對得上了，再看這一態能不能做這件事。
    private func fits(_ wish: WristWish) -> WristVerdict {
        switch (wish.move, Machine.phaseOf(state, now: now)) {
        case (.start, .idle):
            guard let tagId = wish.tagId,
                  state.settings.types.contains(where: { $0.id == tagId })
            else {
                return .refuse(.changed)
            }
            return .start(tagId: tagId)
        case (.keep, .bell): return .keep
        case (.back, .rest): return .back
        default: return .refuse(.changed)
        }
    }
}
