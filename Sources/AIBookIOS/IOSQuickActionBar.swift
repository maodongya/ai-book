import SwiftUI

/// 页底横向快捷条。每颗按钮按文字撑开，可左右滑动。
struct IOSQuickActionBar<Actions: View>: View {
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                actions()
            }
            .padding(.horizontal, IOSLayout.chromeHorizontalPadding)
            .padding(.vertical, IOSLayout.chromeVerticalPadding)
        }
        .iosPanelChrome(edge: .top)
    }
}

/// 底栏与顶栏共用：`.bordered` + 墨色 tint（阶段 B3）。
struct IOSQuickActionButton: View {
    let titleKey: String
    var systemImage: String?
    var disabled = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            quickActionLabel
        }
        .buttonStyle(.bordered)
        .tint(IOSPaper.ink)
        .disabled(disabled)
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