import SwiftUI
import UIKit

/// iOS reports a shake to the key window. We forward it as a notification
/// so any SwiftUI view can listen with `.onShake { }`.
extension Notification.Name {
    static let deviceDidShake = Notification.Name("dirah.deviceDidShake")
}

extension UIWindow {
    open override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        super.motionEnded(motion, with: event)
        if motion == .motionShake {
            NotificationCenter.default.post(name: .deviceDidShake, object: nil)
        }
    }
}

private struct ShakeModifier: ViewModifier {
    let isEnabled: Bool
    let action: () -> Void

    func body(content: Content) -> some View {
        content.onReceive(NotificationCenter.default.publisher(for: .deviceDidShake)) { _ in
            if isEnabled { action() }
        }
    }
}

extension View {
    func onShake(isEnabled: Bool = true, perform action: @escaping () -> Void) -> some View {
        modifier(ShakeModifier(isEnabled: isEnabled, action: action))
    }
}
