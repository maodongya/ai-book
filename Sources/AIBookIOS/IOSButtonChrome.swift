import SwiftUI

extension View {
    /// 墨色描边按钮：与 `IOSQuickActionButton` 一致，各主题可读。
    func iosInkBorderedButtonStyle() -> some View {
        buttonStyle(.bordered)
            .tint(IOSPaper.buttonBorderTint)
    }

    /// 主题令牌实心按钮：禁止用 `IOSPaper.ink` 当 prominent tint。
    func iosProminentButtonStyle() -> some View {
        foregroundStyle(IOSPaper.buttonProminentText)
            .buttonStyle(.borderedProminent)
            .tint(IOSPaper.buttonFill)
    }

    /// 分段控件选中色跟墨色/纸面协调。
    func iosSegmentedControlTint() -> some View {
        tint(IOSPaper.ink)
    }
}

/// 设置里语言多选：选中用实心令牌，未选中用描边。
struct IOSLanguageChipButtonStyle: ViewModifier {
    let selected: Bool

    func body(content: Content) -> some View {
        if selected {
            content.iosProminentButtonStyle()
        } else {
            content
                .foregroundStyle(IOSPaper.inkMuted)
                .iosInkBorderedButtonStyle()
        }
    }
}