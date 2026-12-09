import SwiftUI
import UIKit

extension View {
    /// 半頁有改過時下滑不關，改叫 onAttempt（跳問句）；沒改過照常一滑就關。
    /// SwiftUI 只有「擋住」，沒有「被擋住時告訴我」，所以接 UIKit 的「試著關」。
    func dismissGuard(active: Bool, onAttempt: @escaping () -> Void) -> some View {
        interactiveDismissDisabled(active)
            .background(DismissGuardHook(onAttempt: onAttempt))
    }
}

/// 掛在半頁裡的空殼，用來摸到這張半頁的 presentationController。
private struct DismissGuardHook: UIViewControllerRepresentable {
    var onAttempt: () -> Void

    func makeUIViewController(context _: Context) -> DismissGuardController {
        DismissGuardController()
    }

    func updateUIViewController(_ controller: DismissGuardController, context _: Context) {
        controller.onAttempt = onAttempt
    }
}

private final class DismissGuardController: UIViewController {
    var onAttempt: () -> Void = {}
    private var relay: DismissRelay?

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard relay == nil, let presentation = sheetPresentation() else { return }
        let relay = DismissRelay(original: presentation.delegate) { [weak self] in
            self?.onAttempt()
        }
        presentation.delegate = relay
        self.relay = relay
    }

    /// 往上找到被 present 出來的那一層，就是這張半頁。
    private func sheetPresentation() -> UIPresentationController? {
        var top: UIViewController = self
        while let parent = top.parent {
            top = parent
        }
        return top.presentingViewController == nil ? nil : top.presentationController
    }
}

/// 插在 SwiftUI 自己的 delegate 前面：「試著關」先轉給它再叫 onAttempt，其他全部原封轉給它，
/// 半頁的開關與 isPresented 照 SwiftUI 原本的方式走。delegate 是弱參照，所以這裡要抓牢原本那個。
@MainActor
private final class DismissRelay: NSObject, UIAdaptivePresentationControllerDelegate {
    private let original: UIAdaptivePresentationControllerDelegate?
    private let onAttempt: () -> Void

    init(original: UIAdaptivePresentationControllerDelegate?, onAttempt: @escaping () -> Void) {
        self.original = original
        self.onAttempt = onAttempt
    }

    override func responds(to aSelector: Selector?) -> Bool {
        super.responds(to: aSelector) || (original?.responds(to: aSelector) ?? false)
    }

    override func forwardingTarget(for aSelector: Selector?) -> Any? {
        original?.responds(to: aSelector) == true ? original : nil
    }

    func presentationControllerDidAttemptToDismiss(_ controller: UIPresentationController) {
        original?.presentationControllerDidAttemptToDismiss?(controller)
        onAttempt()
    }
}
