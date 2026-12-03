import Foundation

/// 读书通道模型设置。与 Mac `AppSettings` 读书档案共用 `aiBook.book.*` 与 `LLMProfileStore`。
@MainActor
final class IOSModelSettings: ObservableObject {
    private enum Key {
        static let provider = "aiBook.book.provider"
        static let baseURL = "aiBook.book.baseURL"
        static let model = "aiBook.book.model"
        static let apiKey = "aiBook.book.apiKey"
        static let contextPercent = "aiBook.book.contextPercent"
        static let legacyBaseURL = "aiBook.ios.baseURL"
        static let legacyModel = "aiBook.ios.model"
        static let legacyApiKey = "aiBook.ios.apiKey"
    }

    @Published var bookProvider: LLMProvider {
        didSet {
            guard bookProvider != oldValue else { return }
            guard !suppressBookProfilePersistence else { return }
            persistBookProfile(for: oldValue)
            defaults.set(bookProvider.rawValue, forKey: Key.provider)
            loadBookProfile(for: bookProvider)
        }
    }

    @Published var baseURL: String {
        didSet {
            defaults.set(baseURL, forKey: Key.baseURL)
            guard !suppressBookProfilePersistence else { return }
            persistBookProfile(for: bookProvider)
        }
    }

    @Published var model: String {
        didSet {
            defaults.set(model, forKey: Key.model)
            guard !suppressBookProfilePersistence else { return }
            persistBookProfile(for: bookProvider)
        }
    }

    @Published var apiKey: String {
        didSet {
            defaults.set(apiKey, forKey: Key.apiKey)
            guard !suppressBookProfilePersistence else { return }
            persistBookProfile(for: bookProvider)
        }
    }

    @Published var bookContextPercent: Double {
        didSet { defaults.set(bookContextPercent, forKey: Key.contextPercent) }
    }

    /// 讲解/翻译目标语言变更时递增，驱动设置页与菜单刷新。
    @Published private(set) var bookLanguageRevision = 0

    private let defaults: UserDefaults
    private var suppressBookProfilePersistence = false

    var isReady: Bool {
        LLMProfileStore.isConfigured(for: bookProvider, scope: .book)
    }

    /// 与设置页「测联」相同：按当前提供商从分档档案解析网关、模型与 Key。
    var resolvedBookConfiguration: LLMConfiguration {
        LLMProfileStore.resolvedConfiguration(for: bookProvider, scope: .book)
    }

    var configuredBookProviders: [LLMProvider] {
        LLMProfileStore.configuredProviders(scope: .book)
    }

    var bookLLMDisplayLabel: String {
        LLMConnector.displayLabel(provider: bookProvider, model: model)
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        suppressBookProfilePersistence = true
        defer { suppressBookProfilePersistence = false }

        Self.migrateLegacyIOSKeysIfNeeded(defaults: defaults)
        LLMProfileStore.migrateLegacyFlatStorageIfNeeded()

        let storedBookProvider = defaults.string(forKey: Key.provider)
        let bookWasLocal = storedBookProvider == LLMProvider.retiredLocalRawValue
        var resolvedBookProvider = LLMProvider.resolved(stored: storedBookProvider, fallback: .openAI)
        let bookProfile = LLMProfileStore.profile(for: resolvedBookProvider, scope: .book)
        var resolvedBookURL = Self.storedNonEmpty(defaults: defaults, key: Key.baseURL)
            ?? (bookProfile.baseURL.isEmpty ? resolvedBookProvider.defaultBaseURL : bookProfile.baseURL)
        var resolvedBookModel = Self.storedNonEmpty(defaults: defaults, key: Key.model)
            ?? (bookProfile.model.isEmpty ? resolvedBookProvider.defaultModel : bookProfile.model)
        var resolvedBookKey = Self.storedNonEmpty(defaults: defaults, key: Key.apiKey) ?? bookProfile.apiKey
        let bookStillLocal = bookWasLocal
            || (storedBookProvider == nil && LLMProvider.looksLikeRetiredLocal(baseURL: resolvedBookURL, model: resolvedBookModel))
        if bookStillLocal {
            resolvedBookProvider = .openAI
            if LLMProvider.looksLikeRetiredLocal(baseURL: resolvedBookURL, model: resolvedBookModel) || bookWasLocal {
                resolvedBookURL = resolvedBookProvider.defaultBaseURL
                resolvedBookModel = resolvedBookProvider.defaultModel
                resolvedBookKey = ""
            }
            defaults.set(resolvedBookProvider.rawValue, forKey: Key.provider)
            defaults.set(resolvedBookURL, forKey: Key.baseURL)
            defaults.set(resolvedBookModel, forKey: Key.model)
            defaults.set(resolvedBookKey, forKey: Key.apiKey)
        }

        bookProvider = resolvedBookProvider
        baseURL = resolvedBookURL
        model = resolvedBookModel
        apiKey = resolvedBookKey

        var storedPercent = defaults.object(forKey: Key.contextPercent) as? Double ?? 50
        if storedPercent > 0, storedPercent <= 1.0 {
            storedPercent *= 100
        }
        bookContextPercent = storedPercent
    }

    func loadBookProfile(for provider: LLMProvider) {
        suppressBookProfilePersistence = true
        defer { suppressBookProfilePersistence = false }

        let resolved = LLMProfileStore.resolvedConfiguration(for: provider, scope: .book)
        baseURL = resolved.baseURL
        model = resolved.model
        apiKey = resolved.apiKey
    }

    func applyBookProviderDefaults() {
        let profile = LLMProfileStore.profile(for: bookProvider, scope: .book)
        if profile.baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            baseURL = bookProvider.defaultBaseURL
        } else {
            baseURL = profile.baseURL
        }
        if profile.model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            model = bookProvider.defaultModel
        } else {
            model = profile.model
        }
        apiKey = profile.apiKey
    }

    func persistBookProfile(for provider: LLMProvider) {
        LLMProfileStore.save(
            LLMProfile(apiKey: apiKey, baseURL: baseURL, model: model),
            for: provider,
            scope: .book
        )
    }

    func translationTargetLanguages(appLanguage: BookAppLanguage) -> [TranslationTargetLanguage] {
        TranslationTargetLanguageStore.loadSelection(appLanguage: appLanguage)
    }

    func explanationTargetLanguages(appLanguage: BookAppLanguage) -> [TranslationTargetLanguage] {
        ExplanationTargetLanguageStore.loadSelection(appLanguage: appLanguage)
    }

    /// 与 Mac `AppSettings.toggleTranslationTargetLanguage` 一致。
    func toggleTranslationTargetLanguage(_ language: TranslationTargetLanguage, appLanguage: BookAppLanguage) {
        guard TranslationTargetLanguage.selectableTargets.contains(language) else { return }
        var next = translationTargetLanguages(appLanguage: appLanguage)
        if let index = next.firstIndex(of: language) {
            guard next.count > 1 else { return }
            next.remove(at: index)
        } else {
            next.append(language)
        }
        TranslationTargetLanguageStore.saveSelection(TranslationTargetLanguage.orderedSelection(next))
        bookLanguageRevision += 1
    }

    func bumpBookLanguageRevision() {
        bookLanguageRevision += 1
    }

    /// 与 Mac `AppSettings.toggleExplanationTargetLanguage` 一致。
    func toggleExplanationTargetLanguage(_ language: TranslationTargetLanguage, appLanguage: BookAppLanguage) {
        guard TranslationTargetLanguage.selectableTargets.contains(language) else { return }
        var next = explanationTargetLanguages(appLanguage: appLanguage)
        if let index = next.firstIndex(of: language) {
            guard next.count > 1 else { return }
            next.remove(at: index)
        } else {
            next.append(language)
        }
        ExplanationTargetLanguageStore.saveSelection(TranslationTargetLanguage.orderedSelection(next))
        bookLanguageRevision += 1
    }

    /// UserDefaults 里存了空字符串时仍回落到分档档案（真机常见：扁平 Key 空、DeepSeek 档案已有 Key）。
    private static func storedNonEmpty(defaults: UserDefaults, key: String) -> String? {
        guard let stored = defaults.string(forKey: key) else { return nil }
        let trimmed = stored.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func migrateLegacyIOSKeysIfNeeded(defaults: UserDefaults) {
        if defaults.string(forKey: Key.baseURL)?.isEmpty != false,
           let legacy = defaults.string(forKey: Key.legacyBaseURL), !legacy.isEmpty {
            defaults.set(legacy, forKey: Key.baseURL)
        }
        if defaults.string(forKey: Key.model)?.isEmpty != false,
           let legacy = defaults.string(forKey: Key.legacyModel), !legacy.isEmpty {
            defaults.set(legacy, forKey: Key.model)
        }
        if defaults.string(forKey: Key.apiKey)?.isEmpty != false,
           let legacy = defaults.string(forKey: Key.legacyApiKey), !legacy.isEmpty {
            defaults.set(legacy, forKey: Key.apiKey)
        }
    }
}