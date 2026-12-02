import Foundation

/// 设置页「测试连接」。与 `LLMService.testConnection` 同逻辑，供 iOS 等不链入完整 LLMService 的目标使用。
enum LLMConnectionTest {
    static func testConnection(configuration: LLMConfiguration) async throws {
        let configuration = await preparedConfiguration(configuration)
        if configuration.provider.requiresAPIKey && configuration.apiKey.isEmpty {
            throw LLMServiceError.missingAPIKey(provider: configuration.provider)
        }

        let trimmedBaseURL = configuration.baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmedBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + "/chat/completions") else {
            throw LLMServiceError.invalidURL
        }

        var payload: [String: Any] = [
            "model": configuration.model,
            "messages": [
                ["role": "user", "content": "ping"],
            ],
            "max_tokens": 16,
        ]
        applySamplingTemperature(0, provider: configuration.provider, to: &payload)

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        applyAuthorizationHeader(to: &request, apiKey: configuration.apiKey)
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw LLMServiceError.invalidResponse
        }

        guard (200 ... 299).contains(httpResponse.statusCode) else {
            var message = parseErrorMessage(from: data, provider: configuration.provider)
                ?? "连接失败（HTTP \(httpResponse.statusCode)）"
            if configuration.provider == .qwen {
                message = QwenBailianConfig.enrichError(message, baseURL: configuration.baseURL)
            }
            throw LLMServiceError.apiError(message, provider: configuration.provider)
        }
    }

    private static func preparedConfiguration(_ configuration: LLMConfiguration) async -> LLMConfiguration {
        let config = normalizedConfiguration(configuration)
        if config.provider == .qwen {
            return QwenBailianConfig.preparedConfiguration(config)
        }
        return config
    }

    private static func normalizedConfiguration(_ configuration: LLMConfiguration) -> LLMConfiguration {
        LLMConfiguration(
            provider: configuration.provider,
            baseURL: configuration.baseURL.trimmingCharacters(in: .whitespacesAndNewlines),
            model: configuration.model.trimmingCharacters(in: .whitespacesAndNewlines),
            apiKey: LLMProfileStore.sanitizedKey(configuration.apiKey)
        )
    }

    private static func applySamplingTemperature(_ temperature: Double, provider: LLMProvider, to payload: inout [String: Any]) {
        guard !provider.omitsSamplingTemperature else { return }
        payload["temperature"] = temperature
    }

    private static func applyAuthorizationHeader(to request: inout URLRequest, apiKey: String) {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        request.setValue("Bearer \(trimmed)", forHTTPHeaderField: "Authorization")
    }

    private static func parseErrorMessage(from data: Data, provider: LLMProvider) -> String? {
        if provider == .qwen {
            return QwenBailianConfig.parseAPIErrorMessage(from: data)
        }
        guard
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let error = json["error"] as? [String: Any],
            let message = error["message"] as? String
        else {
            return String(data: data, encoding: .utf8)
        }
        return message
    }
}