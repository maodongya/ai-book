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
        localization: IOSLocalizationSettings
    ) -> some View {
        IOSBookLanguageTargetSheetMenuButton(
            kind: .explanation,
            settings: settings,
            localization: localization
        )
    }

    @ViewBuilder
    static func translationTargetLanguages(
        settings: IOSModelSettings,
        localization: IOSLocalizationSettings
    ) -> some View {
        IOSBookLanguageTargetSheetMenuButton(
            kind: .translation,
            settings: settings,
            localization: localization
        )
    }
}