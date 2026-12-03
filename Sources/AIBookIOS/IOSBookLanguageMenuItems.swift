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

    /// 打开顶层 Sheet，可连续勾选多种目标语言后点「完成」（避免 Menu 点一项就关）。
    @ViewBuilder
    static func openTranslationTargetLanguages(openPicker: @escaping (IOSBookLanguageTargetKind) -> Void) -> some View {
        Button(BookL10n.string("translation.target.title")) {
            openPicker(.translation)
        }
    }

    @ViewBuilder
    static func openExplanationTargetLanguages(openPicker: @escaping (IOSBookLanguageTargetKind) -> Void) -> some View {
        Button(BookL10n.string("explanation.target.title")) {
            openPicker(.explanation)
        }
    }

    @ViewBuilder
    static func targetLanguageEntries(openPicker: @escaping (IOSBookLanguageTargetKind) -> Void) -> some View {
        openTranslationTargetLanguages(openPicker: openPicker)
        openExplanationTargetLanguages(openPicker: openPicker)
    }
}