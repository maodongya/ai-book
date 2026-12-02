import SwiftUI

/// 读书多提供商档案。逻辑对齐 Mac `LLMProfilesSettingsView`（scope = .book）。
struct IOSLLMProfilesSettingsView: View {
    @ObservedObject var settings: IOSModelSettings
    @ObservedObject var localization: IOSLocalizationSettings

    @State private var drafts: [LLMProvider: LLMProfile] = [:]
    @State private var expandedProviders: Set<LLMProvider> = []
    @State private var testingProvider: LLMProvider?
    @State private var testResults: [LLMProvider: (success: Bool, message: String)] = [:]

    private var activeProvider: LLMProvider { settings.bookProvider }

    var body: some View {
        let _ = localization.localizationRevision
        VStack(alignment: .leading, spacing: 14) {
            summaryRow

            HStack {
                Text(BookL10n.string("label.currentUse"))
                    .font(.subheadline)
                    .foregroundStyle(IOSPaper.ink)
                Picker(BookL10n.string("llm.activeProvider"), selection: $settings.bookProvider) {
                    ForEach(LLMProvider.allCases) { provider in
                        Text(providerPickerLabel(provider)).tag(provider)
                    }
                }
                .pickerStyle(.menu)
                .tint(IOSPaper.ink)
            }
            .onChange(of: settings.bookProvider) { _, _ in
                settings.applyBookProviderDefaults()
                expandedProviders.insert(settings.bookProvider)
            }

            Text(BookL10n.string("llm.scope.bookHint"))
                .font(.footnote)
                .foregroundStyle(IOSPaper.inkMuted)

            ForEach(LLMProvider.allCases) { provider in
                providerCard(provider)
            }
        }
        .onAppear {
            loadDrafts()
            expandedProviders = [activeProvider]
        }
    }

    private var summaryRow: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.seal.fill")
                .foregroundStyle(settings.configuredBookProviders.isEmpty ? IOSPaper.inkMuted : .green)
            Text(BookL10n.format(
                "llm.providersConfigured",
                settings.configuredBookProviders.count,
                LLMProvider.allCases.count
            ))
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(IOSPaper.ink)
            if !settings.configuredBookProviders.isEmpty {
                Text(settings.configuredBookProviders.map(\.rawValue).joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(IOSPaper.inkMuted)
                    .lineLimit(2)
            }
        }
    }

    private func providerPickerLabel(_ provider: LLMProvider) -> String {
        let profile = storedProfile(for: provider)
        if LLMConnector.isConfigured(provider: provider, apiKey: profile.apiKey) {
            return "\(provider.rawValue) ✓"
        }
        return provider.rawValue
    }

    private func providerCard(_ provider: LLMProvider) -> some View {
        let isExpanded = expandedProviders.contains(provider)
        let isActive = activeProvider == provider
        let draft = drafts[provider] ?? storedProfile(for: provider)
        let isConfigured = LLMConnector.isConfigured(provider: provider, apiKey: draft.apiKey)

        return VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    if isExpanded { expandedProviders.remove(provider) }
                    else { expandedProviders.insert(provider) }
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(IOSPaper.inkMuted)
                    Text(provider.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(IOSPaper.ink)
                    if isActive {
                        Text(BookL10n.string("label.current"))
                            .font(.caption2)
                            .foregroundStyle(IOSPaper.buttonProminentText)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(IOSPaper.buttonFill))
                    }
                    Spacer()
                    if isConfigured {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }
                    if let name = draft.model.trimmingCharacters(in: .whitespacesAndNewlines).nonEmptyIOS {
                        Text(name)
                            .font(.caption)
                            .foregroundStyle(IOSPaper.inkMuted)
                            .lineLimit(1)
                    }
                }
                .padding(.vertical, 10)
            }
            .buttonStyle(.plain)

            if isExpanded {
                VStack(alignment: .leading, spacing: 12) {
                    Text(provider.readingHint)
                        .font(.footnote)
                        .foregroundStyle(IOSPaper.inkMuted)

                    if provider == .qwen {
                        qwenFields(provider: provider, draft: draft)
                    } else {
                        profileField(BookL10n.string("llm.apiAddress"), text: binding(for: provider, keyPath: \.baseURL))
                        if provider.suggestedModels.isEmpty {
                            profileField(BookL10n.string("qwen.modelName"), text: binding(for: provider, keyPath: \.model))
                        } else {
                            suggestedModelFields(provider: provider, draft: draft)
                        }
                    }

                    if provider.showsAPIKeyField {
                        secureField(provider.apiKeyFieldLabel, text: binding(for: provider, keyPath: \.apiKey))
                    }

                    HStack(spacing: 10) {
                        Button(BookL10n.string("action.saveProvider")) {
                            saveProfile(for: provider)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(IOSPaper.buttonFill)

                        if activeProvider != provider {
                            Button(BookL10n.string("action.setActive")) {
                                settings.bookProvider = provider
                            }
                            .buttonStyle(.bordered)
                        }

                        Button {
                            testProfile(for: provider)
                        } label: {
                            Label(
                                testingProvider == provider ? BookL10n.string("llm.testing") : BookL10n.string("llm.testConnection"),
                                systemImage: "antenna.radiowaves.left.and.right"
                            )
                        }
                        .buttonStyle(.bordered)
                        .disabled(testingProvider == provider || !LLMConnector.isConfigured(provider: provider, apiKey: draft.apiKey))
                    }

                    if let result = testResults[provider] {
                        Text(result.message)
                            .font(.caption)
                            .foregroundStyle(result.success ? .green : IOSPaper.ink)
                            .lineLimit(3)
                    }
                }
                .padding(.bottom, 8)
            }
        }
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(IOSPaper.panel.opacity(isActive ? 1 : 0.6))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(IOSPaper.panelBorder, lineWidth: 1)
                )
        )
    }

    private func suggestedModelFields(provider: LLMProvider, draft: LLMProfile) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(BookL10n.string("qwen.modelName"))
                .font(.caption)
                .foregroundStyle(IOSPaper.ink)
            Picker(BookL10n.string("label.model"), selection: binding(for: provider, keyPath: \.model)) {
                ForEach(provider.modelChoices(including: draft.model), id: \.self) { name in
                    Text(name).tag(name)
                }
            }
            .pickerStyle(.menu)
            profileField(BookL10n.string("llm.manualModelID"), text: binding(for: provider, keyPath: \.model))
        }
    }

    private func qwenFields(provider: LLMProvider, draft: LLMProfile) -> some View {
        let region = QwenBailianRegion.detect(from: draft.baseURL) ?? QwenBailianConfig.defaultRegion
        return VStack(alignment: .leading, spacing: 12) {
            Picker(BookL10n.string("qwen.region"), selection: Binding(
                get: { region },
                set: { applyQwenRegion($0, for: provider) }
            )) {
                ForEach(QwenBailianRegion.allCases) { item in
                    Text(item.label).tag(item)
                }
            }
            .pickerStyle(.segmented)
            Text(region.consoleHint)
                .font(.footnote)
                .foregroundStyle(IOSPaper.inkMuted)

            profileField(BookL10n.string("llm.apiAddressBase"), text: binding(for: provider, keyPath: \.baseURL))

            VStack(alignment: .leading, spacing: 6) {
                Text(BookL10n.string("qwen.modelName"))
                    .font(.caption)
                Picker(BookL10n.string("label.model"), selection: binding(for: provider, keyPath: \.model)) {
                    ForEach(QwenBailianConfig.suggestedModels, id: \.self) { name in
                        Text(name).tag(name)
                    }
                }
                .pickerStyle(.menu)
                profileField(BookL10n.string("llm.manualModelID"), text: binding(for: provider, keyPath: \.model))
            }
        }
    }

    private func profileField(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(IOSPaper.inkMuted)
            TextField(title, text: text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
    }

    private func secureField(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(IOSPaper.inkMuted)
            SecureField(title, text: text)
        }
    }

    private func storedProfile(for provider: LLMProvider) -> LLMProfile {
        LLMProfileStore.profile(for: provider, scope: .book)
    }

    private func binding(for provider: LLMProvider, keyPath: WritableKeyPath<LLMProfile, String>) -> Binding<String> {
        Binding(
            get: { drafts[provider]?[keyPath: keyPath] ?? storedProfile(for: provider)[keyPath: keyPath] },
            set: { newValue in
                var profile = drafts[provider] ?? storedProfile(for: provider)
                profile[keyPath: keyPath] = newValue
                drafts[provider] = profile
            }
        )
    }

    private func loadDrafts() {
        var loaded: [LLMProvider: LLMProfile] = [:]
        for provider in LLMProvider.allCases {
            loaded[provider] = storedProfile(for: provider)
        }
        drafts = loaded
    }

    private func saveProfile(for provider: LLMProvider) {
        let profile = drafts[provider] ?? storedProfile(for: provider)
        LLMProfileStore.save(profile, for: provider, scope: .book)
        if activeProvider == provider {
            settings.loadBookProfile(for: provider)
        }
        testResults[provider] = nil
    }

    private func applyQwenRegion(_ region: QwenBailianRegion, for provider: LLMProvider) {
        var profile = drafts[provider] ?? storedProfile(for: provider)
        profile.baseURL = region.compatibleBaseURL
        drafts[provider] = profile
    }

    private func testProfile(for provider: LLMProvider) {
        let draft = drafts[provider] ?? storedProfile(for: provider)
        LLMProfileStore.save(draft, for: provider, scope: .book)
        let configuration = LLMProfileStore.resolvedConfiguration(for: provider, scope: .book)
        testingProvider = provider
        testResults[provider] = nil
        Task {
            do {
                try await LLMConnectionTest.testConnection(configuration: configuration)
                let label = LLMConnector.displayLabel(provider: provider, model: configuration.model)
                testResults[provider] = (true, BookL10n.format("llm.connectedTest", label))
            } catch {
                testResults[provider] = (false, error.localizedDescription)
            }
            testingProvider = nil
        }
    }
}

private extension String {
    var nonEmptyIOS: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}