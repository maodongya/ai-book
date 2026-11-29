import SwiftUI
import UIKit

/// 键盘弹起时为页底追问条等留出高度（阶段 I-A3）。
struct IOSKeyboardAdaptivePadding: ViewModifier {
    @State private var keyboardOverlap: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .padding(.bottom, keyboardOverlap)
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { notification in
                keyboardOverlap = Self.overlap(from: notification)
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                keyboardOverlap = 0
            }
    }

    private static func overlap(from notification: Notification) -> CGFloat {
        guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else {
            return 0
        }
        let screenMaxY = UIScreen.main.bounds.maxY
        return max(0, screenMaxY - frame.origin.y)
    }
}

extension View {
    func iosKeyboardAdaptivePadding() -> some View {
        modifier(IOSKeyboardAdaptivePadding())
    }
}