import SwiftUI
import UIKit

struct ThreeFingerShareGesture: UIViewRepresentable {
    var isEnabled: Bool
    var onShare: () -> Void

    func makeUIView(context: Context) -> ThreeFingerShareGestureView {
        let view = ThreeFingerShareGestureView()
        view.onShare = onShare
        view.swipeRecognizer.isEnabled = isEnabled
        return view
    }

    func updateUIView(_ uiView: ThreeFingerShareGestureView, context: Context) {
        uiView.onShare = onShare
        uiView.swipeRecognizer.isEnabled = isEnabled
    }

    static func dismantleUIView(_ uiView: ThreeFingerShareGestureView, coordinator: ()) {
        uiView.detach()
    }
}

final class ThreeFingerShareGestureView: UIView, UIGestureRecognizerDelegate {
    let swipeRecognizer = UISwipeGestureRecognizer()
    var onShare: (() -> Void)?
    private weak var attachedWindow: UIWindow?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true
        swipeRecognizer.direction = .down
        swipeRecognizer.numberOfTouchesRequired = 3
        swipeRecognizer.delaysTouchesBegan = false
        swipeRecognizer.delaysTouchesEnded = false
        swipeRecognizer.delegate = self
        swipeRecognizer.addTarget(self, action: #selector(handleSwipe(_:)))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window !== attachedWindow else { return }
        detach()
        // Observe descendant touches without placing a touch-blocking overlay over SwiftUI controls.
        attachedWindow = window
        window?.addGestureRecognizer(swipeRecognizer)
    }

    func detach() {
        attachedWindow?.removeGestureRecognizer(swipeRecognizer)
        attachedWindow = nil
    }

    @objc func handleSwipe(_ recognizer: UISwipeGestureRecognizer) {
        guard recognizer.state == .recognized, swipeRecognizer.isEnabled else { return }
        onShare?()
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard swipeRecognizer.isEnabled, !UIAccessibility.isVoiceOverRunning,
              window?.rootViewController?.presentedViewController == nil
        else { return false }
        return bounds.contains(touch.location(in: self))
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }
}
