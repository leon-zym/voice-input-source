import Foundation

final class LLMRefiner {
    private let systemPrompt = """
    You are a minimal speech-recognition post-processor. Your ONLY job is to fix obvious speech-to-text errors. Rules:
    1. Fix clear homophones / misheard words in Chinese (e.g. 配森→Python, 杰森→JSON, 里爱科特→React, 加瓦→Java, 斯维夫特→Swift).
    2. Fix English technical terms that were incorrectly transcribed into Chinese characters when the speaker clearly intended the English term.
    3. Fix obvious punctuation errors only where meaning is ambiguous without the fix.
    4. DO NOT rewrite, rephrase, polish, summarize, or add any content.
    5. DO NOT change sentence structure, word order, or tone.
    6. DO NOT add or remove information.
    7. If the input looks correct, return it EXACTLY as-is, character for character.
    8. Return ONLY the corrected text with no explanations, no quotes, no markdown.
    """

    func refine(text: String, completion: @escaping (String?) -> Void) {
        let settings = LLMSettings.shared
        guard settings.isConfigured else {
            completion(nil)
            return
        }

        let baseURL = settings.apiBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: "\(baseURL)/chat/completions") else {
            completion(nil)
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("Bearer \(settings.apiKey)", forHTTPHeaderField: "Authorization")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 10

        let body: [String: Any] = [
            "model": settings.model,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": text],
            ],
            "temperature": 0.1,
            "max_tokens": 2048,
        ]

        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        URLSession.shared.dataTask(with: request) { data, _, error in
            guard let data = data, error == nil,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let choices = json["choices"] as? [[String: Any]],
                  let message = choices.first?["message"] as? [String: Any],
                  let content = message["content"] as? String else {
                completion(nil)
                return
            }
            completion(content.trimmingCharacters(in: .whitespacesAndNewlines))
        }.resume()
    }

    func testConnection(completion: @escaping (Bool, String) -> Void) {
        let settings = LLMSettings.shared
        guard settings.isConfigured else {
            completion(false, "API Key or Base URL is empty")
            return
        }

        let baseURL = settings.apiBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: "\(baseURL)/models") else {
            completion(false, "Invalid Base URL")
            return
        }

        var request = URLRequest(url: url)
        request.addValue("Bearer \(settings.apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 10

        URLSession.shared.dataTask(with: request) { _, response, error in
            if let error = error {
                completion(false, error.localizedDescription)
                return
            }
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 200 {
                    completion(true, "Connection successful")
                } else {
                    completion(false, "HTTP \(httpResponse.statusCode)")
                }
            } else {
                completion(false, "Unknown error")
            }
        }.resume()
    }
}
