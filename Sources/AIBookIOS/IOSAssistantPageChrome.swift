import SwiftUI

/// 讲解/翻译页顶工具条：语言分段与对照开关同一行，并排时不再重复大标题。
struct IOSAssistantContentToolbar: View {
    let inSplitColumn: Bool
    var languageIDs: [String] = []
    @Binding var activeLanguageID: String
    @Binding var comparing: Bool
    let compareTitleKey: String

    var body: some View {
        let pad = IOSLayout.bodyHorizontalPadding(isSplitColumn: inSplitColumn)
        HStack(alignment: .center, spacing: 10) {
            if languageIDs.count > 1 {
                Picker("", selection: $activeLanguageID) {
                    ForEach(languageIDs, id: \.self) { id in
                        Text(IOSLanguageLabels.displayName(for: id)).tag(id)
                    }
                }
                .pickerStyle(.segmented)
                .iosSegmentedControlTint()
                .frame(maxWidth: inSplitColumn ? 220 : 280)
            }
            Spacer(minLength: 8)
            IOSAssistantCompareToggle(isOn: $comparing, titleKey: compareTitleKey)
        }
        .padding(.horizontal, pad)
        .padding(.vertical, IOSLayout.assistantToolbarVerticalPadding)
        .background(IOSPaper.panel.opacity(inSplitColumn ? 0.55 : 0.35))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(IOSPaper.panelBorder.opacity(0.65))
                .frame(height: 1)
        }
    }
}

/// 对照表开关：选中时用实心令牌，未选中描边。
struct IOSAssistantCompareToggle: View {
    @Binding var isOn: Bool
    let titleKey: String

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            Label(
                BookL10n.string(titleKey),
                systemImage: isOn ? "rectangle.split.2x1.fill" : "rectangle.split.2x1"
            )
            .font(.subheadline.weight(.medium))
            .lineLimit(1)
        }
        .modifier(IOSAssistantCompareToggleStyle(active: isOn))
    }
}

private struct IOSAssistantCompareToggleStyle: ViewModifier {
    let active: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if active {
            content
                .foregroundStyle(IOSPaper.buttonProminentText)
                .buttonStyle(.borderedProminent)
                .tint(IOSPaper.buttonFill)
        } else {
            content
                .foregroundStyle(IOSPaper.buttonBorderedLabel)
                .buttonStyle(.bordered)
                .tint(IOSPaper.buttonBorderTint)
        }
    }
}

/// 空状态主操作：iPad 并排时横排快捷条，全屏时竖排大按钮。
struct IOSAssistantEmptyActions<Content: View>: View {
    let inSplitColumn: Bool
    @ViewBuilder var actions: () -> Content

    var body: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 24)
            if inSplitColumn {
                IOSQuickActionBar {
                    actions()
                }
            } else {
                VStack(spacing: 12) {
                    actions()
                }
                .frame(maxWidth: 420)
            }
            Spacer(minLength: 24)
        }
        .padding(.horizontal, IOSLayout.emptyStateHorizontalPadding)
    }
}

/// 空状态里的单颗操作，并排栏与全屏页复用。
struct IOSAssistantEmptyActionButton: View {
    let titleKey: String
    var disabled = false
    let action: () -> Void

    var body: some View {
        IOSQuickActionButton(
            titleKey: titleKey,
            disabled: disabled,
            minHitHeight: IOSLayout.emptyStateButtonMinHeight,
            action: action
        )
    }
}