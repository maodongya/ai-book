import SwiftUI

/// 讲解或翻译的「目标语言」多选；每次点选立即写入 UserDefaults，与 Mac 设置页一致。
enum IOSBookLanguageTargetKind {
    case translation
    case explanation

    var titleKey: String {
        switch self {
        case .translation: return "translation.target.title"
        case .explanation: return "explanation.target.title"
        }
    }

    var hintKey: String {
        switch self {
        case .translation: return "translation.target.multiHint"
        case .explanation: return "explanation.target.multiHint"
        }
    }
}

/// 多选列表：可连续勾选多种语言，菜单关闭后仍可在本页一次选多项。
struct IOSBookLanguageTargetPicker: View {
    let kind: IOSBookLanguageTargetKind
    @ObservedObject var settings: IOSModelSettings
    @ObservedObject var localization: IOSLocalizationSettings

    var body: some View {
        let _ = localization.localizationRevision
        let _ = settings.bookLanguageRevision
        let selected = currentSelection
        VStack(alignment: .leading, spacing: 8) {
            ForEach(TranslationTargetLanguage.selectableTargets) { language in
                let isOn = selected.contains(language)
                Toggle(language.localizedName, isOn: Binding(
                    get: { isOn },
                    set: { on in
                        if on != isOn {
                            toggle(language)
                        }
                    }
                ))
                .tint(IOSPaper.buttonFill)
                .disabled(isOn && selected.count == 1)
            }
            Text(BookL10n.string(kind.hintKey))
                .font(.footnote)
                .foregroundStyle(IOSPaper.inkMuted)
        }
    }

    private var currentSelection: [TranslationTargetLanguage] {
        switch kind {
        case .translation:
            return settings.translationTargetLanguages(appLanguage: localization.appLanguage)
        case .explanation:
            return settings.explanationTargetLanguages(appLanguage: localization.appLanguage)
        }
    }

    private func toggle(_ language: TranslationTargetLanguage) {
        switch kind {
        case .translation:
            settings.toggleTranslationTargetLanguage(language, appLanguage: localization.appLanguage)
        case .explanation:
            settings.toggleExplanationTargetLanguage(language, appLanguage: localization.appLanguage)
        }
    }
}

/// 半屏 sheet：讲解/翻译页与 ⋯ 菜单「一次多选」用。
struct IOSBookLanguageTargetPickerSheet: View {
    let kind: IOSBookLanguageTargetKind
    @ObservedObject var settings: IOSModelSettings
    @ObservedObject var localization: IOSLocalizationSettings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let _ = localization.localizationRevision
        NavigationStack {
            Form {
                Section {
                    IOSBookLanguageTargetPicker(
                        kind: kind,
                        settings: settings,
                        localization: localization
                    )
                }
            }
            .scrollContentBackground(.hidden)
            .background(IOSPaper.page)
            .navigationTitle(BookL10n.string(kind.titleKey))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(BookL10n.string("action.done")) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// 当前已选语言摘要 + 打开多选 sheet。
struct IOSBookLanguageTargetSummaryRow: View {
    let kind: IOSBookLanguageTargetKind
    @ObservedObject var settings: IOSModelSettings
    @ObservedObject var localization: IOSLocalizationSettings
    @State private var showPicker = false

    var body: some View {
        let _ = localization.localizationRevision
        let _ = settings.bookLanguageRevision
        VStack(alignment: .leading, spacing: 6) {
            Text(BookL10n.string(kind.titleKey))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(IOSPaper.inkMuted)
            Button {
                showPicker = true
            } label: {
                HStack(spacing: 8) {
                    Text(summaryLine)
                        .font(.subheadline)
                        .foregroundStyle(IOSPaper.ink)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(IOSPaper.inkMuted)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(IOSPaper.panel)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(IOSPaper.panelBorder, lineWidth: 1)
                        )
                )
            }
            .buttonStyle(.plain)
        }
        .sheet(isPresented: $showPicker) {
            IOSBookLanguageTargetPickerSheet(
                kind: kind,
                settings: settings,
                localization: localization
            )
        }
    }

    private var summaryLine: String {
        let languages: [TranslationTargetLanguage]
        switch kind {
        case .translation:
            languages = settings.translationTargetLanguages(appLanguage: localization.appLanguage)
        case .explanation:
            languages = settings.explanationTargetLanguages(appLanguage: localization.appLanguage)
        }
        return languages.map(\.localizedName).joined(separator: " · ")
    }
}

/// ⋯ 菜单里打开多选 sheet（避免 Menu 点一项就关闭、只能逐个添加）。
struct IOSBookLanguageTargetSheetMenuButton: View {
    let kind: IOSBookLanguageTargetKind
    @ObservedObject var settings: IOSModelSettings
    @ObservedObject var localization: IOSLocalizationSettings
    @State private var showPicker = false

    var body: some View {
        Button(BookL10n.string(kind.titleKey)) {
            showPicker = true
        }
        .sheet(isPresented: $showPicker) {
            IOSBookLanguageTargetPickerSheet(
                kind: kind,
                settings: settings,
                localization: localization
            )
        }
    }
}