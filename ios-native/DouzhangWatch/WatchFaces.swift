import SwiftUI

/// 待機：營火、選標籤、開始。
struct WatchIdle: View {
    let face: WristFace

    @Environment(WristPhone.self) private var phone
    @State private var picking = WatchShot.current == .tags

    var body: some View {
        VStack(spacing: WatchTokens.gap) {
            WatchSprite(rows: LogoFireGrid.lit, cell: WatchTokens.fire)
            if let tag = phone.tag {
                Button { picking = true } label: { WatchTagLine(tag: tag, tail: tag.lenText) }
                    .buttonStyle(WatchPlainStyle())
                    .accessibilityHint(WristWords.pickTag)
                WatchAction(label: WristWords.start) {
                    phone.press(.start, on: face, tagId: tag.id)
                }
            }
        }
        .sheet(isPresented: $picking) { WatchTags(picking: $picking) }
    }
}

/// 選標籤的那一張：點一個就回去。只換錶上這一趟要開的，不改手機主畫面選著的。
struct WatchTags: View {
    @Binding var picking: Bool

    @Environment(WristPhone.self) private var phone

    var body: some View {
        ScrollView {
            VStack(spacing: WatchTokens.gap) {
                ForEach(phone.card?.tags ?? []) { tag in
                    let isPicked = tag.id == phone.tag?.id
                    Button {
                        phone.pickedId = tag.id
                        picking = false
                    } label: {
                        WatchTagLine(tag: tag, tail: tag.lenText)
                    }
                    .buttonStyle(WatchPlainStyle(isPicked: isPicked))
                    .accessibilityAddTraits(isPicked ? .isSelected : [])
                }
            }
            .padding(.horizontal, WatchTokens.side)
        }
        .background(WatchTokens.night.ignoresSafeArea())
        .navigationTitle(WristWords.pickTag)
        .modifier(WatchShotType())
    }
}

/// 計時中：標籤、還剩多久、走了多少、營火旁邊的村民。沒有按鈕：作廢、記一筆在手機上做。
struct WatchFocus: View {
    let span: WristSpan
    let time: Millis
    let isDim: Bool

    @Environment(WristPhone.self) private var phone

    var body: some View {
        VStack(spacing: WatchTokens.gap) {
            if let tag = phone.card?.tag {
                WatchTagLine(tag: tag, tail: "")
            }
            WatchClock(span: span, time: time, isDim: isDim)
            WatchBar(part: WristText.part(span, at: time))
            WatchCamp(cheers: false, time: isDim ? 0 : time)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WristWords.leftA11y(
            phone.card?.tag?.name ?? WristWords.focusing,
            minutes: WristText.minutes(WristText.left(span, at: time))
        ))
    }
}

/// 響了：村民舉手，收下。寫給自己的那句在手機上寫。
struct WatchBell: View {
    let face: WristFace
    let time: Millis

    @Environment(WristPhone.self) private var phone

    var body: some View {
        VStack(spacing: WatchTokens.gap) {
            HStack(spacing: WatchTokens.gap) {
                Text(WristWords.ripe)
                    .font(WatchTokens.head)
                    .foregroundStyle(WatchTokens.gold)
                    .fixedSize()
                if let tag = phone.card?.tag {
                    WatchTagLine(tag: tag, tail: "")
                }
            }
            WatchCamp(cheers: true, time: time)
            WatchAction(label: WristWords.keep) { phone.press(.keep, on: face) }
        }
    }
}

/// 休息中：還剩多久（「我自己決定」的不倒數），回來了。
struct WatchRest: View {
    let face: WristFace
    let span: WristSpan
    let time: Millis
    let isDim: Bool

    @Environment(WristPhone.self) private var phone

    var body: some View {
        VStack(spacing: WatchTokens.gap) {
            Text(WristWords.resting)
                .font(span.endAt == nil ? WatchTokens.head : WatchTokens.tag)
                .foregroundStyle(WatchTokens.ink)
            if span.endAt == nil {
                WatchCamp(cheers: false, time: isDim ? 0 : time)
            } else {
                WatchClock(span: span, time: time, isDim: isDim)
                WatchBar(part: WristText.part(span, at: time))
            }
            WatchAction(label: WristWords.back) { phone.press(.back, on: face) }
        }
    }
}
