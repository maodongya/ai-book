import SwiftUI

/// 讲解/翻译目标语言与节选占比。与 Mac 共用 UserDefaults 键。
struct IOSBookLanguageSettings: View {
    @ObservedObject var localization: IOSLocalizationSettings
    @ObservedObject var settings: IOSModelSettings

    var body: some View {
        let _ = localization.localizationRevision
        let _ = settings.bookLanguageRevision
        VStack(alignment: .leading, spacing: 16) {
            IOSBookLanguageTargetPicker(
                kind: .translation,
                settings: settings,
                localization: localization
            )

            IOSBookLanguageTargetPicker(
                kind: .explanation,
                settings: settings,
                localization: localization
            )

            VStack(alignment: .leading, spacing: 6) {
                Text(BookL10n.string("context.label.excerpt"))
                    .font(.subheadline.weight(.semibold))
                Slider(value: $settings.bookContextPercent, in: 10 ... 100, step: 5)
                Text("\(Int(settings.bookContextPercent))%")
                    .font(.caption)
                    .foregroundStyle(IOSPaper.inkMuted)
            }
        }
    }
}