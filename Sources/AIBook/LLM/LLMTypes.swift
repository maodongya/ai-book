import Foundation

/// 一次请求用的提供商、基址、模型、Key。发请求前会再 prepared。
struct LLMConfiguration {
    let provider: LLMProvider
    let baseURL: String
    let model: String
    let apiKey: String
}

/// 读书聊天流式事件。工具循环用 LLMToolStreamPartial，不走这里。
enum LLMStreamEvent {
    case textDelta(String)
    case done(text: String)
    case error(String)
}

typealias LLMToolStreamPartial = (_ reasoningDelta: String?, _ contentDelta: String?) -> Void

/// 请求失败。文案给设置页/聊天气泡，不要再包一层。
enum LLMServiceError: LocalizedError {
    case missingAPIKey(provider: LLMProvider)
    case invalidURL
    case invalidResponse
    case apiError(String, provider: LLMProvider)
    case cancelled
    case contextWindowExceeded(used: Int, limit: Int, model: String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey(let provider):
            return "请先在设置中为「\(provider.rawValue)」配置 API Key。"
        case .invalidURL:
            return "API 地址无效，请检查设置。"
        case .invalidResponse:
            return "大模型返回了无法解析的响应。"
        case .apiError(let message, let provider):
            return LLMServiceErrorPresenter.enrich(message, provider: provider)
        case .cancelled:
            return "已取消请求。"
        case .contextWindowExceeded(let used, let limit, let model):
            return "当前模型 \(model) 上下文 token 已超限（\(TokenDisplay.format(used))/\(TokenDisplay.format(limit))）。请清空对话或换用更大上下文的模型。"
        }
    }
}

/// 把 URLError / 原串加成「去哪开 Key」。
enum LLMServiceErrorPresenter {
    static func message(for error: Error, provider: LLMProvider, baseURL: String? = nil) -> String {
        if let llmError = error as? LLMServiceError {
            return llmError.errorDescription ?? error.localizedDescription
        }
        return enrich(error.localizedDescription, provider: provider, baseURL: baseURL)
    }

    static func enrich(_ message: String, provider: LLMProvider, baseURL: String? = nil) -> String {
        let lower = message.lowercased()

        guard lower.contains("api key") || lower.contains("apikey") || lower.contains("incorrect") else {
            return message
        }

        switch provider {
        case .qwen:
            return QwenBailianConfig.enrichError(
                """
                \(message)

                提示：在百炼「API」页创建 Key（sk- 开头），地域须与 Base URL 一致（默认北京：\(QwenBailianConfig.defaultBaseURL)）。也可设置环境变量 DASHSCOPE_API_KEY 或 ai-book/dashscope.local.env。
                """,
                baseURL: baseURL ?? QwenBailianConfig.defaultBaseURL
            )
        case .zhipu:
            return """
            \(message)

            提示：请在智谱开放平台创建 Key，并在设置中为「智谱」单独保存。
            """
        default:
            return """
            \(message)

            提示：请在设置中为当前提供商「\(provider.rawValue)」填写正确的 API Key，或使用「测试连接」验证。
            """
        }
    }
}