import Foundation

/// Apple Watch 計時跟 app 的接頭。手機是唯一的帳本：錶送「想做什麼」來，這裡走跟畫面上的按鈕同一組動作，
/// 所以存檔、通知、鎖定卡片、擋 app 都照平常對齊；做完把最新的一小份狀態回給錶。
extension AppModel {
    /// 開 app 那一刻接上（AppDelegate）。截圖走查與單元測試不接。
    func startWrist() {
        guard !LaunchOptions.isScripted else { return }
        wrist.start(
            onReady: { [weak self] in self?.syncWrist(force: true) },
            onWish: { [weak self] wish in
                await self?.hear(wish) ?? WristAnswer(refusal: .trouble, note: nil)
            }
        )
    }

    /// 狀態、標籤、買了沒變了就送一次。還不知道買了沒先不送：送了「沒買」，錶上會閃一下那一頁。
    func syncWrist(force: Bool = false) {
        guard loaded, !wrist.isIdle, let card = wristCard(wristStatus) else { return }
        wrist.send(card, force: force)
    }

    private var wristStatus: FullStatus {
        fullStatus == .unknown ? wrist.known : fullStatus
    }

    private func wristCard(_ status: FullStatus) -> WristCard? {
        guard status != .unknown else { return nil }
        let now = settled()
        return WristPlan.card(
            now,
            hasFull: FullRule.allows(.watch, status: status),
            tint: { LivePlan.hex(Tokens.Tomato.body(now.tint(of: $0), dark: false)) },
            lenText: { Words.typeLen(idleLen($0)) }
        )
    }

    /// 錶送來一件事。app 可能是被它在背景叫醒的：先等存檔讀完、問到買了沒，再看做不做。
    /// 「看」與「做」中間不准有 await，不然兩下會看到同一個狀態、都做下去。
    func hear(_ wish: WristWish) async -> WristAnswer {
        // 跟系統要一點時間：通知排好、存檔落地之前不准被收掉
        let grace = BackgroundGrace()
        await waitLoaded()
        let status = await askWristFull()
        // 在背景停了很久：先把過期的休息、自己開始的下一趟補上，再看現在是哪一段
        tick()
        let desk = WristDesk(
            state: settled(),
            now: TimeText.nowMillis(),
            full: status,
            isUnreadable: unreadable,
            done: wrist.done
        )
        let refusal = act(desk.verdict(wish), id: wish.id)
        coverWrist(status)
        flushSaves()
        let note = wristCard(status).map { WristNote(card: $0, madeAt: TimeText.nowMillis()) }
        Task {
            await notifier.flush()
            await live.flush()
            grace.end()
        }
        return WristAnswer(refusal: refusal, note: note)
    }

    private func act(_ verdict: WristVerdict, id: String) -> WristNo? {
        switch verdict {
        case let .refuse(reason): return reason
        case .nothing: return nil
        case let .start(tagId): begin(typeId: tagId)
        // 手機鈴響頁打到一半的那句跟著收下，跟在手機上按是同一回事
        case .keep: keep(text: state.focusRun?.draft ?? "")
        case .back: backFromRest()
        }
        wrist.remember(id)
        return nil
    }

    /// 買了沒。畫面在的話 RootView 已經告訴過；在背景被叫醒時沒有畫面，自己問 Apple 一次。
    /// 問到的只給錶與擋板用，不寫進 fullStatus：那會連同步一起打開，可是部落的小本子要等畫面出來才接上。
    private func askWristFull() async -> FullStatus {
        guard fullStatus == .unknown else { return fullStatus }
        let shop = Purchases()
        await shop.refresh()
        wrist.known = shop.status
        return wristStatus
    }

    /// 沒有畫面時 syncGates 不知道買了沒，擋板會停著不動；這裡補蓋、補解開。
    private func coverWrist(_ status: FullStatus) {
        guard fullStatus == .unknown else { return }
        shield.apply(Gates.shield(state, now: TimeText.nowMillis(), status: status))
    }
}
