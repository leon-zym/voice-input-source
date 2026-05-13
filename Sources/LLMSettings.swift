import Foundation

final class LLMSettings {
    static let shared = LLMSettings()

    private let defaults = UserDefaults.standard
    private enum Keys {
        static let enabled = "llm_enabled"
        static let apiBaseURL = "llm_api_base_url"
        static let apiKey = "llm_api_key"
        static let model = "llm_model"
    }

    var isEnabled: Bool {
        get { defaults.bool(forKey: Keys.enabled) }
        set { defaults.set(newValue, forKey: Keys.enabled) }
    }

    var apiBaseURL: String {
        get { defaults.string(forKey: Keys.apiBaseURL) ?? "https://api.openai.com/v1" }
        set { defaults.set(newValue, forKey: Keys.apiBaseURL) }
    }

    var apiKey: String {
        get { defaults.string(forKey: Keys.apiKey) ?? "" }
        set { defaults.set(newValue, forKey: Keys.apiKey) }
    }

    var model: String {
        get { defaults.string(forKey: Keys.model) ?? "gpt-4o-mini" }
        set { defaults.set(newValue, forKey: Keys.model) }
    }

    var isConfigured: Bool {
        !apiKey.isEmpty && !apiBaseURL.isEmpty && !model.isEmpty
    }

    private init() {}
}
