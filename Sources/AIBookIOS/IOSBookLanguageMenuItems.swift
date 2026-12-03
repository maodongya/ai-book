import SwiftUI

/// 讲解/翻译菜单里的「显示语言」与「目标语言」多选，对齐 Mac 工具栏菜单。
@MainActor
enum IOSBookLanguageMenuItems {
    @ViewBuilder
    static func explanationDisplayLanguages(document: IOSDocument) -> some View {
        let ids = document.explanationLanguageIDs
        if ids.count >= 2 {
            Menu(BookL10n.string("explanation.displayLanguage")) {
                ForEach(ids, id: \.self) { id in
                    Button {
                        document.showStoredExplanationLanguage(id)
                    } label: {
                        if document.activeLanguageID == id {
                            Label(IOSLanguageLabels.displayName(for: id), systemImage: "checkmark")
                        } else {
                            Text(IOSLanguageLabels.displayName(for: id))
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    static func translationDisplayLanguages(document: IOSDocument) -> some View {
        let ids = document.translationLanguageIDs
        if ids.count >= 2 {
            Menu(BookL10n.string("translation.displayLanguage")) {
                ForEach(ids, id: \.self) { id in
                    Button {
                        document.showStoredTranslationLanguage(id)
                    } label: {
                        if document.activeLanguageID == id {
                            Label(IOSLanguageLabels.displayName(for: id), systemImage: "checkmark")
                        } else {
                            Text(IOSLanguageLabels.displayName(for: id))
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    static func explanationTargetLanguages(
        settings: IOSModelSettings,
        appLanguage: BookAppLanguage
    ) -> some View {
        let _ = settings.bookLanguageRevision
        let selected = settings.explanationTargetLanguages(appLanguage: appLanguage)
        Menu(BookL10n.string("explanation.target.title")) {
            ForEach(TranslationTargetLanguage.selectableTargets) { language in
                let isOn = selected.contains(language)
                Button {
                    settings.toggleExplanationTargetLanguage(language, appLanguage: appLanguage)
                } label: {
                    if isOn {
                        Label(language.localizedName, systemImage: "checkmark")
                    } else {
                        Text(language.localizedName)
                    }
                }
                .disabled(isOn && selected.count == 1)
            }
        }
    }

    @ViewBuilder
    static func translationTargetLanguages(
        settings: IOSModelSettings,
        appLanguage: BookAppLanguage
    ) -> some View {
        let _ = settings.bookLanguageRevision
        let selected = settings.translationTargetLanguages(appLanguage: appLanguage)
        Menu(BookL10n.string("translation.target.title")) {
            ForEach(TranslationTargetLanguage.selectableTargets) { language in
                let isOn = selected.contains(language)
                Button {
                    settings.toggleTranslationTargetLanguage(language, appLanguage: appLanguage)
                } label: {
                    if isOn {
                        Label(language.localizedName, systemImage: "checkmark")
                    } else {
                        Text(language.localizedName)
                    }
                }
                .disabled(isOn && selected.count == 1)
            }
        }
    }
}