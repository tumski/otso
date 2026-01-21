import Foundation

enum WhisperModel: String, CaseIterable, Equatable {
    case tiny = "openai_whisper-tiny"
    case base = "openai_whisper-base"
    case small = "openai_whisper-small"
    case medium = "openai_whisper-medium"
    case largev3 = "openai_whisper-large-v3"
    case largev3Turbo = "openai_whisper-large-v3-turbo"

    var displayName: String {
        switch self {
        case .tiny: return "Tiny"
        case .base: return "Base"
        case .small: return "Small"
        case .medium: return "Medium"
        case .largev3: return "Large V3"
        case .largev3Turbo: return "Large V3 Turbo"
        }
    }

    var sizeDescription: String {
        switch self {
        case .tiny: return "~75MB"
        case .base: return "~145MB"
        case .small: return "~465MB"
        case .medium: return "~1.5GB"
        case .largev3: return "~3GB"
        case .largev3Turbo: return "~1.6GB"
        }
    }

    var modelId: String {
        rawValue
    }

    static var defaultModel: WhisperModel {
        .small
    }
}
