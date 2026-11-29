import SwiftUI
import UIKit

/// 设置页：风格预设与阅读字体。纹样在 iOS 不画，但开关与 Mac 共用偏好，便于同步。
struct IOSStyleSettingsView: View {
    @ObservedObject var styleManager: BookStyleManager
    @ObservedObject var localization: IOSLocalizationSettings
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @AppStorage(IOSLayout.phoneTypographyHintStorageKey) private var phoneTypographyHintShown = false
    @AppStorage(IOSLayout.phoneDynamicTypeClampHintStorageKey) private var phoneDynamicTypeClampHintShown = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    private var showsDynamicTypeClampHint: Bool {
        !isPad && dynamicTypeSize >= .xxxLarge
    }

    private var presetColumns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: 10),
            count: IOSLayout.stylePresetGridColumnCount
        )
    }

    private var usesWideAppearanceLayout: Bool {
        isPad && horizontalSizeClass == .regular
    }

    var body: some View {
        let _ = localization.localizationRevision // 预设名跟界面语言
        let _ = styleManager.revision // 选中态跟令牌
        Group {
            if usesWideAppearanceLayout {
                HStack(alignment: .top, spacing: 20) {
                    themePresetsSection
                        .frame(maxWidth: .infinity, alignment: .leading)
                    typographySection
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    themePresetsSection
                    typographySection
                }
            }
        }
    }

    private var themePresetsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(BookL10n.string("settings.themePresets"))
                .font(.headline)
                .foregroundStyle(IOSPaper.ink)
            LazyVGrid(columns: presetColumns, spacing: 12) {
                ForEach(BookStylePresetID.allCases) { preset in
                    presetCard(preset)
                }
            }
            Text(styleManager.presetID.localizedSummary)
                .font(.footnote)
                .foregroundStyle(IOSPaper.inkMuted)
        }
    }

    /// 一块预设缩略，点选立刻换令牌。
    private func presetCard(_ preset: BookStylePresetID) -> some View {
        let tokens = BookStyleCatalog.baseTokens(for: preset)
        let selected = styleManager.presetID == preset
        return Button {
            styleManager.selectPreset(preset) // 与 Mac 同一落盘键
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tokens.colors.pageLeft)
                    .frame(height: isPad ? 52 : 44)
                    .overlay {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(
                                selected ? tokens.colors.chromeAccent : tokens.colors.pageEdge.opacity(0.6),
                                lineWidth: selected ? 2 : 1
                            )
                    }
                Text(preset.localizedDisplayName)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(IOSPaper.ink)
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
    }

    /// 阅读字体与字号，与 Mac 目录项一致；旁侧实时预览。
    private var typographySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            phoneTypographyHintBanner
            phoneDynamicTypeClampHintBanner
            Text(BookL10n.string("label.readingTypography"))
                .font(.headline)
                .foregroundStyle(IOSPaper.ink)
            Text(BookL10n.string("label.readingTypographyHint"))
                .font(.footnote)
                .foregroundStyle(IOSPaper.inkMuted)
            Picker(BookL10n.string("label.font"), selection: $styleManager.readingFontFamilyID) {
                ForEach(BookStyleCatalog.readingFontFamilyOptions) { option in
                    Text(option.localizedDisplayName).tag(option.id)
                }
            }
            Picker(BookL10n.string("label.fontSize"), selection: readingSizeBinding) {
                Text(BookL10n.string("label.followTheme")).tag(Optional<Double>.none)
                ForEach(BookStyleCatalog.readingSizes, id: \.self) { size in
                    Text("\(Int(size))").tag(Optional(size))
                }
            }
            IOSTypographyPreviewPanel(styleManager: styleManager)
        }
    }

    /// iPhone 首次进入外观时提示推荐字号/字体（阶段 I-A1）。
    @ViewBuilder
    private var phoneTypographyHintBanner: some View {
        if !isPad, !phoneTypographyHintShown {
            HStack(alignment: .top, spacing: 10) {
                Text(BookL10n.string("ios.settings.phoneTypographyHint"))
                    .font(.footnote)
                    .foregroundStyle(IOSPaper.ink)
                Spacer(minLength: 4)
                Button(BookL10n.string("alert.cancel")) {
                    phoneTypographyHintShown = true
                }
                .font(.footnote.weight(.medium))
            }
            .padding(IOSLayout.chromeVerticalPadding)
            .background(IOSPaper.panel, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(IOSPaper.panelBorder, lineWidth: 1)
            }
            .accessibilityIdentifier("ios.settings.phoneTypographyHint")
        }
    }

    /// 系统特大字时说明正文不低于 16pt（阶段 I-B4）。
    @ViewBuilder
    private var phoneDynamicTypeClampHintBanner: some View {
        if showsDynamicTypeClampHint, !phoneDynamicTypeClampHintShown {
            HStack(alignment: .top, spacing: 10) {
                Text(BookL10n.string("ios.settings.phoneDynamicTypeClampHint"))
                    .font(.footnote)
                    .foregroundStyle(IOSPaper.ink)
                Spacer(minLength: 4)
                Button(BookL10n.string("alert.cancel")) {
                    phoneDynamicTypeClampHintShown = true
                }
                .font(.footnote.weight(.medium))
            }
            .padding(IOSLayout.chromeVerticalPadding)
            .background(IOSPaper.panel, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(IOSPaper.panelBorder, lineWidth: 1)
            }
            .accessibilityIdentifier("ios.settings.phoneDynamicTypeClampHint")
        }
    }

    /// nil 表示跟随主题字号。
    private var readingSizeBinding: Binding<Double?> {
        Binding(
            get: { styleManager.readingFontSizeOverride },
            set: { styleManager.readingFontSizeOverride = $0 }
        )
    }
}