import SwiftUI
import UIKit

/// 页底横向快捷条。每颗按钮按文字撑开，可左右滑动。
struct IOSQuickActionBar<Actions: View>: View {
    var verticalPadding: CGFloat?
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                actions()
            }
            .padding(.horizontal, IOSLayout.chromeHorizontalPadding)
            .padding(.vertical, verticalPadding ?? IOSLayout.chromeVerticalPadding)
        }
        .iosPanelChrome(edge: .top)
    }
}

/// 底栏与顶栏共用：`.bordered` + 墨色 tint（阶段 B3）。
struct IOSQuickActionButton: View {
    let titleKey: String
    var systemImage: String?
    var disabled = false
    /// 空状态等场景保证 44pt 触控高（阶段 I-B）。
    var minHitHeight: CGFloat? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            quickActionLabel
        }
        .buttonStyle(.bordered)
        .tint(IOSPaper.ink)
        .disabled(disabled)
        .modifier(IOSEmptyStateMinHitHeight(height: minHitHeight))
    }

    @ViewBuilder
    private var quickActionLabel: some View {
        if let systemImage {
            Label(BookL10n.string(titleKey), systemImage: systemImage)
                .font(.subheadline)
                .foregroundStyle(IOSPaper.ink)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        } else {
            Text(BookL10n.string(titleKey))
                .font(.subheadline)
                .foregroundStyle(IOSPaper.ink) // 与书页墨色一致，不用系统蓝
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false) // 按文案定宽
        }
    }
}

private struct IOSEmptyStateMinHitHeight: ViewModifier {
    let height: CGFloat?

    func body(content: Content) -> some View {
        if let height {
            content.frame(minHeight: height)
        } else {
            content
        }
    }
}

extension IOSQuickActionButton {
    /// iPhone 空状态主按钮：墨色 bordered + 44pt 高。
    static func emptyState(titleKey: String, disabled: Bool = false, action: @escaping () -> Void) -> IOSQuickActionButton {
        let minHeight = UIDevice.current.userInterfaceIdiom == .phone
            ? IOSLayout.emptyStateButtonMinHeight
            : nil
        return IOSQuickActionButton(
            titleKey: titleKey,
            disabled: disabled,
            minHitHeight: minHeight,
            action: action
        )
    }
}