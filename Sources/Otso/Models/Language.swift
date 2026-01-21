import Foundation

enum Language: String, CaseIterable, Equatable {
    case english = "en"
    case polish = "pl"

    var displayName: String {
        switch self {
        case .english: return "English"
        case .polish: return "Polski"
        }
    }

    var code: String {
        rawValue
    }

    static var defaultLanguage: Language {
        .english
    }
}
