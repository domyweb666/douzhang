import Foundation

/// 收下那一下的擺法檔在背景寫：整份編碼加寫檔放在主執行緒，祭拜開始的那幾格會掉。
/// 做法照 StateWriter：一條序列佇列，還沒開始寫的那份被新的蓋掉。
/// 其他動作（蓋、拆、釘）照舊當場寫；當場寫之前先叫 stop，舊的才不會晚到、蓋掉新的。
final class TribeWriter: @unchecked Sendable {
    private let file: TribeFile
    private let queue = DispatchQueue(label: "org.domyweb.douzhang.tribe", qos: .userInitiated)
    private let lock = NSLock()
    private struct Job {
        var saved: TribeSaved
        var turn: Int
        var done: @MainActor (Error?) -> Void
    }

    private var waiting: Job?
    /// 每交一份、每次叫停加一：晚到的舊結果不報
    private var turn = 0
    /// 最後交的那一份還沒報結果
    private var isOwing = false
    private var lastError: Error?

    init(file: TribeFile) {
        self.file = file
    }

    /// 寫完回主執行緒叫 done，成功是 nil；被後來的蓋掉的那份不會叫。
    func write(_ saved: TribeSaved, done: @escaping @MainActor (Error?) -> Void) {
        let isFirst = lock.withLock {
            let wasEmpty = waiting == nil
            turn += 1
            isOwing = true
            waiting = Job(saved: saved, turn: turn, done: done)
            return wasEmpty
        }
        guard isFirst else { return }
        queue.async { self.writeWaiting() }
    }

    /// 接著要當場寫更新的一份：排著的不寫了，正在寫的等它寫完。
    func stop() {
        let wasBusy = lock.withLock {
            defer {
                waiting = nil
                turn += 1
                isOwing = false
            }
            return isOwing
        }
        if wasBusy {
            queue.sync {}
        }
    }

    /// 等交進來的寫完，回最後那一份的結果；沒有在等的是 nil。之後那一份不再叫 done。
    func flush() -> Result<Void, Error>? {
        guard lock.withLock({ isOwing }) else { return nil }
        queue.sync {}
        return lock.withLock {
            turn += 1
            isOwing = false
            return lastError.map { .failure($0) } ?? .success(())
        }
    }

    private func writeWaiting() {
        let next = lock.withLock {
            defer { waiting = nil }
            return waiting
        }
        guard let next else { return }
        var found: Error?
        do {
            try file.write(next.saved)
        } catch {
            found = error
        }
        let problem = found
        lock.withLock { lastError = problem }
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                guard self.settle(next.turn) else { return }
                next.done(problem)
            }
        }
    }

    /// 還是最後那一份才報。
    private func settle(_ mine: Int) -> Bool {
        lock.withLock {
            guard isOwing, mine == turn else { return false }
            isOwing = false
            return true
        }
    }
}
