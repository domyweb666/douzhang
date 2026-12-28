import SwiftUI

/// 開發版的截圖走查（scripts/watch_screens.sh）：用環境變數擺出某一態，不連手機。正式版一律沒有。
enum WatchShot: String {
    case empty, locked, idle, tags, focus, bell, rest, own, far, huge
    case bellFar, restFar

    /// iPhone 不在旁邊的那幾張
    var isFar: Bool {
        [.far, .bellFar, .restFar].contains(self)
    }

    static var current: WatchShot? {
        #if DEBUG
            return ProcessInfo.processInfo.environment["DOUZHANG_WRIST"].flatMap(WatchShot.init)
        #else
            return nil
        #endif
    }

    #if DEBUG
        private static let minute = 60000.0
        private static let samples = [
            WristTag(id: "work", name: "工作", lenText: "25 分", tint: 0xD9573F),
            WristTag(id: "study", name: "學習", lenText: "50 分", tint: 0x6FA35A),
            WristTag(id: "move", name: "運動", lenText: "15 分", tint: 0xE0A13C),
        ]

        func note(now: Millis) -> WristNote? {
            var card = WristCard(hasFull: true)
            card.tag = Self.samples[0]
            card.tags = Self.samples
            switch self {
            case .empty: return nil
            case .locked: card = .locked
            case .idle, .tags, .far, .huge: break
            case .focus: set(&card, .focus, now: now, past: 12, left: 13)
            case .bell, .bellFar: set(&card, .focus, now: now, past: 26, left: -1)
            case .rest, .restFar: set(&card, .rest, now: now, past: 1, left: 4)
            case .own: set(&card, .rest, now: now, past: 1, left: nil)
            }
            return WristNote(card: card, madeAt: now)
        }

        private func set(
            _ card: inout WristCard,
            _ stage: WristStage,
            now: Millis,
            past: Double,
            left: Double?
        ) {
            card.stage = stage
            card.span = WristSpan(
                startAt: now - past * Self.minute,
                endAt: left.map { now + $0 * Self.minute }
            )
        }
    #endif
}

/// 走查「字開到最大」那一張：直接指定字級。平常不動，跟著錶的設定。
struct WatchShotType: ViewModifier {
    func body(content: Content) -> some View {
        if WatchShot.current == .huge {
            content.dynamicTypeSize(.accessibility3)
        } else {
            content
        }
    }
}
