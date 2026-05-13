import Foundation

final class LanguageManager {
    static let shared = LanguageManager()

    private let key = "selectedLocaleIdentifier"

    var currentLocaleIdentifier: String {
        get { UserDefaults.standard.string(forKey: key) ?? "zh-CN" }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }

    private init() {}
}
