import UIKit

/// When the app was last touched, anywhere in it: left alone for a while, the animal on the stage nods off.
/// It only notes the time; the touches go on to whatever is under the finger.
@MainActor
enum LastTouch {
    private(set) static var at = Date()
    private static var watching = false

    /// How long it waits before nodding off, in seconds. Short enough to be seen before the iPhone locks itself.
    static let patience: Double = {
        #if DEBUG
        // SLOTH_PATIENCE=5: don't wait so long, to try it in the simulator
        if let s = ProcessInfo.processInfo.environment["SLOTH_PATIENCE"].flatMap(Double.init) { return s }
        #endif
        return 25
    }()

    static func note() { at = Date() }

    static func watch() {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows where !(window.gestureRecognizers ?? []).contains(where: { $0 is Watcher }) {
                window.addGestureRecognizer(Watcher())
            }
        }
        guard !watching else { return }
        watching = true
        // Typing (the keyboard has its own window) and coming back to the app count too
        for name in [UITextField.textDidChangeNotification, UITextView.textDidChangeNotification, UIApplication.didBecomeActiveNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in MainActor.assumeIsolated { note() } }
        }
    }

    private final class Watcher: UIGestureRecognizer {
        init() {
            super.init(target: nil, action: nil)
            cancelsTouchesInView = false
            delaysTouchesBegan = false
            delaysTouchesEnded = false
        }
        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            LastTouch.note()
            state = .failed
        }
        override func canPrevent(_ other: UIGestureRecognizer) -> Bool { false }
        override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }
    }
}
