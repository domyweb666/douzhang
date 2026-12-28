import Foundation
import Observation

/// 現在在哪一層：地面（主畫面），或地窖裡的倉庫、日記、行囊（介面以玩法重排 GG1）。
/// 主畫面永遠掛在下面，不是 home 時地窖疊在上面（RootView）。
enum Page: Hashable {
    case home, store, diary, pack
}

/// 有意義的那幾刻各數一次，RootView 照著震一下。只活在記憶體裡，不存檔。
struct Pulses: Equatable {
    /// 收下一顆
    var kept = 0
    /// 拿掉東西：作廢、停下來、刪標籤、清空
    var removed = 0
    /// 開著 app 時剛好到點響了。勿擾模式會把通知聲擋掉，手上就只剩這一下
    var rang = 0
}

/// 殼：開機讀檔、每一拍看時鐘、到點換畫面、每次改動就存、狀態變了就重排通知。
/// 狀態機在 Core/Machine.swift，畫面在 Screens/。每個動作先算新狀態（純函式），再 commit。
/// 動作在 AppModel+Actions，備份在 AppModel+Backup，白噪音、擋 app、聚焦模式在 AppModel+Gates，
/// iCloud 同步的接頭在 AppModel+Cloud，成就在 AppModel+Achievements。
@MainActor
@Observable
final class AppModel {
    /// 存著的狀態。過期的休息每一拍收掉，所以畫面讀到的就是現在這一態。
    private(set) var state = Store.blank()
    /// 還在讀檔時是 false，畫面先空著；也還不准存檔，不然空的那份會蓋掉存著的
    private(set) var loaded = false
    /// 每一拍都換。只給計時中、休息、鈴響那幾個畫面讀：別的畫面讀它會跟著一秒重算四次（11-22 卡頓的原因之一）
    private(set) var now = TimeText.nowMillis()
    /// 今天是哪一天：換日那一拍才換。番茄架、待機主畫面讀這個，不讀 now
    private(set) var todayKey = Store.dayKey(TimeText.nowMillis())
    private(set) var phase = Phase.idle
    /// 存不進去：畫面最上面顯示那一行
    private(set) var saveFailed = false
    /// 本機檔讀不懂：先不覆蓋，只有匯入或清空能換掉
    private(set) var unreadable = false
    var notif = NotifStatus.undetermined
    var page = Page.home
    /// 剛清空過：番茄架的空狀態換一句話
    var wiped = false
    /// 作廢答完回待機，開始鈕上面那一行（這週同一個原因第幾顆）。按開始或滑到別頁就收掉，不存檔
    var idleLine: String?
    /// 待機點大時間改的長度：只算下一顆，不改標籤原本的長度（多米 12-10：「換時間不該改掉原有的預設時間，
    /// 因為一個可能是例外」）。開始那一顆就用掉、清掉；不存檔，關掉 app 就回標籤的長度
    var onceLen: OnceLen?
    /// 收下、拿掉東西各數一次：RootView 看到數字變了就震一下
    var pulses = Pulses()

    // MARK: 備份（AppModel+Backup）

    /// 設定頁備份區下面那一行；沒事是 nil
    var backupProblem: BackupProblem?
    var lastBackup: Millis?
    /// 選好、讀得懂、也備份過現在的資料了，等使用者按「換掉」
    var pendingImport: AppState?
    /// 匯出寫好的暫存檔：有值就開系統的分享選單
    var exportFile: ExportFile?
    /// 正在背景整理表格（AppModel+Table）：再點一次不重做
    @ObservationIgnored var makingTable = false

    // MARK: 白噪音、擋 app、聚焦模式（AppModel+Gates）

    /// 聚焦模式跟著哪一顆開著；那顆響了、結束、再做一下，就自動回直向
    var zenFor: String?
    /// 離開聚焦模式時，主畫面要直接開的那張半頁
    var homeSheetRequest: HomeSheet?
    /// 待機時開著背景音半頁：邊選邊聽
    var previewing = false
    /// 背景音音量軸正在拉：放手才存，拉的途中先用這個音量播，邊拉邊聽
    @ObservationIgnored var ambienceDraft: Double?
    var shieldCount = 0
    /// 完整版買了沒。由 RootView 照 Purchases 傳進來，不存檔
    var fullStatus = FullStatus.unknown

    @ObservationIgnored let file: StateFile
    @ObservationIgnored private let writer: StateWriter
    @ObservationIgnored let backups: BackupFiles
    @ObservationIgnored let cloud: CloudLink
    /// 寫進行事曆（AppModel+Table）
    @ObservationIgnored let calendar: CalendarLink
    @ObservationIgnored let notifier = Notifier()
    /// 鎖定畫面與動態島那張卡（AppModel+Live）
    @ObservationIgnored let live = LiveIsland()
    /// 桌面與鎖定畫面的小工具：寫給它們的那一包與部落的小圖（App/WidgetShelf）
    @ObservationIgnored let widgets = WidgetShelf()
    /// Apple Watch（AppModel+Wrist）。沒配對錶、錶上沒裝就什麼都不做
    @ObservationIgnored let wrist = WristLink()
    @ObservationIgnored let soundscape = Soundscape()
    @ObservationIgnored let shield = AppShield()
    @ObservationIgnored let poseWatch = PoseWatch()
    /// 成就本：存在這支手機，不進備份檔（AppModel+Achievements）
    @ObservationIgnored let achievements: VeggieAchievementBook
    /// 所有成就頁開著：設定頁成就卡最下面那列、一次拿到好幾張時點上面那一條，都打開它
    var allAchievementsOpen = false
    @ObservationIgnored private var notifWasOff = false
    /// 背景正在讀檔：畫面重掛時 run 會再叫一次，同一份不讀兩次
    @ObservationIgnored private var loading = false
    /// 在等讀檔讀完的：錶在背景叫醒 app 時，那一下可能比存檔先到
    @ObservationIgnored private var loadWaiters: [CheckedContinuation<Void, Never>] = []

    init(
        file: StateFile = .standard,
        backups: BackupFiles = .standard,
        cloud: CloudLink? = nil,
        calendar: CalendarLink? = nil,
        achievements: VeggieAchievementBook? = nil
    ) {
        self.file = file
        self.achievements = achievements ?? TomatoAchievements.book()
        writer = StateWriter(file: file)
        self.backups = backups
        // 預設參數不准用主執行緒的靜態值（Swift 5 模式），所以在這裡補
        self.cloud = cloud ?? CloudLink.standard
        self.calendar = calendar ?? CalendarLink.standard
    }

    /// 開機讀檔，然後每一拍看一次時鐘，直到畫面收掉。
    func run() async {
        await loadOnce()
        while !Task.isCancelled {
            tick()
            try? await Task.sleep(for: .milliseconds(Params.tickMs))
        }
    }

    /// 讀過、正在讀就不再讀：畫面重掛時 run 會再叫，卡片上的開始鈕也可能在畫面出來前先叫醒 app。
    func loadOnce() async {
        if !loaded, !loading {
            await load()
        }
    }

    /// 等到狀態真的讀好才回來。跟 loadOnce 不同：別人正在讀的話，會等他讀完。
    func waitLoaded() async {
        await loadOnce()
        if !loaded {
            await withCheckedContinuation { loadWaiters.append($0) }
        }
    }

    private func load() async {
        loading = true
        // 讀檔、解析在背景：一年份幾千筆，放主執行緒開機那一下會卡住（效能審查甲4）
        let file = file
        let found = await Task.detached(priority: .userInitiated) { file.load() }.value
        unreadable = found.unreadable
        state = Machine.settle(found.state, now: TimeText.nowMillis(), zone: Store.zoneNow())
        loaded = true
        syncAchievements()
        lastBackup = backups.lastAutoBackupAt()
        shieldCount = shield.count()
        // 開機對齊：系統裡排的通知、擋板、白噪音都要跟現在的狀態一致
        follow(force: true)
        refreshNotif()
        cloud.start(self)
        let waiters = loadWaiters
        loadWaiters = []
        waiters.forEach { $0.resume() }
    }

    /// 每一拍：休息到點沒按也回待機（或自動開始下一顆）；到點那一刻換成鈴響。
    func tick() {
        let time = TimeText.nowMillis()
        if loaded {
            let settled = Machine.settle(state, now: time, zone: Store.zoneNow())
            if settled.current != state.current {
                commit(settled)
            }
            let next = Machine.phaseOf(state, now: time)
            if next != phase {
                let sinceEnd = state.focusRun.map { time - $0.endAt } ?? .infinity
                if next == .bell, phase == .focus, sinceEnd < Params.bellBuzzWindowMs {
                    pulses.rang += 1
                }
                enter(next)
            }
        }
        setClock(time)
    }

    /// 換時鐘：now 每次換；今天只有真的變了才寫，沒變就不吵讀它的畫面。
    private func setClock(_ time: Millis) {
        now = time
        let day = Store.dayKey(time)
        if day != todayKey {
            todayKey = day
        }
    }

    /// 換態：計時中鎖在主畫面，人可能在別頁（休息完自動開始），一樣拉回來。
    private func enter(_ next: Phase) {
        phase = next
        if next == .focus || next == .bell {
            page = .home
        }
        syncGates()
        live.sync(state, now: TimeText.nowMillis())
        widgets.sync(state, now: TimeText.nowMillis())
        syncWrist()
    }

    /// 狀態改了之後：算現在哪一態、對齊通知與那幾個跟著狀態走的開關。
    private func follow(force: Bool = false) {
        let time = TimeText.nowMillis()
        let next = Machine.phaseOf(state, now: time)
        setClock(time)
        if next != phase {
            enter(next)
        } else {
            syncGates()
        }
        notifier.sync(state, now: time, force: force)
        live.sync(state, now: time, force: force)
        widgets.sync(state, now: time, force: force)
        syncWrist(force: force)
    }

    /// 現在這一態（過期的休息先收掉）。動作都從這份算新狀態。
    func settled() -> AppState {
        Machine.settle(state, now: TimeText.nowMillis(), zone: Store.zoneNow())
    }

    /// 換上新狀態並存檔（在背景寫）。本機檔讀不懂時不存（壞檔不蓋）。
    /// 同步在寫成之後才叫（written）；不寫檔時當下叫。
    func commit(_ next: AppState) {
        let daysChanged = next.days != state.days
        state = next
        if unreadable {
            cloud.saved()
        } else {
            save(next)
        }
        follow()
        if daysChanged {
            syncAchievements()
        }
    }

    /// 匯入、清空：整份換掉。這是唯一准蓋掉「讀不懂的本機檔」的路。
    /// 重要又少用：當場寫完，存不存得進去當場知道。
    func replaceAll(_ next: AppState) {
        unreadable = false
        state = next
        save(next)
        follow(force: true)
        syncAchievements(quiet: true)
        flushSaves()
    }

    /// 等背景還沒寫完的都寫進檔：進背景、要讀狀態檔之前。存不進去那一行當場跟上。
    func flushSaves() {
        showSaved(writer.flush())
    }

    private func save(_ next: AppState) {
        guard loaded else { return }
        writer.save(next) { [weak self] isSaved in self?.written(isSaved) }
    }

    /// 寫完一份。寫成了才叫同步：沒存進去的不准傳（準則 5-19），之前存不進去而沒拉成的也在這裡補拉。
    private func written(_ isSaved: Bool) {
        showSaved(isSaved)
        if isSaved {
            cloud.saved()
        }
    }

    /// 存不進去那一行只在變了才動，不多吵畫面。
    private func showSaved(_ isSaved: Bool) {
        if saveFailed == isSaved {
            saveFailed = !isSaved
        }
    }

    /// 回到前景：時鐘立刻重算（鎖屏放過到點回來不閃計時中）；權限可能剛從系統設定改回來。
    func becameActive() {
        tick()
        notifier.clearDelivered()
        refreshNotif()
        cloud.becameActive()
        Task { await calendar.look() }
        // 鎖定畫面的卡片：接回殺掉前那張、收掉待機太久的。還沒讀完檔不對（空狀態會把計時中那張收掉）
        if loaded {
            live.sync(state, now: TimeText.nowMillis(), force: true)
            widgets.sync(state, now: TimeText.nowMillis(), force: true)
            syncWrist()
        }
    }

    /// 權限從沒允許翻成允許時，要重排一次通知。
    private func refreshNotif() {
        Task {
            let status = await notifier.status()
            notif = status
            let isOff = status != .granted
            if !isOff, notifWasOff {
                notifier.sync(state, now: TimeText.nowMillis(), force: true)
            }
            notifWasOff = isOff
        }
    }
}
