import Foundation
import WhisperKit

enum WhisperKitError: Error {
    case modelNotLoaded
    case transcriptionFailed(String)
    case modelLoadFailed(String)
}

actor WhisperKitService {
    private var whisperKit: WhisperKit?
    private var currentModel: WhisperModel?

    /// Technical vocabulary prompt to improve recognition of programming terms
    private let technicalVocabularyPrompt = """
    TypeScript, JavaScript, Node.js, Next.js, React, Vue.js, Svelte, Astro, Tailwind CSS, \
    PostgreSQL, MongoDB, Redis, GraphQL, REST API, JSON, YAML, Docker, Kubernetes, AWS, \
    Vercel, Netlify, GitHub, GitLab, npm, pnpm, yarn, ESLint, Prettier, Webpack, Vite, \
    Rollup, Babel, SWC, tRPC, Prisma, Drizzle, Zod, OpenAI, Claude, Anthropic, LangChain, \
    Mastra, MCP, SSE, WebSocket, OAuth, JWT, UUID, async/await, useState, useEffect, \
    useCallback, useMemo, middleware, endpoint, localhost:3000, .env, package.json, \
    tsconfig.json, Mastra framework, Model Context Protocol
    """

    private static var modelDirectory: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSupport.appendingPathComponent("Otso/Models", isDirectory: true)
    }

    init() {
        // Ensure model directory exists
        try? FileManager.default.createDirectory(at: Self.modelDirectory, withIntermediateDirectories: true)
    }

    func loadModel(_ model: WhisperModel) async throws {
        // Skip if already loaded
        if currentModel == model, whisperKit != nil {
            return
        }

        do {
            let config = WhisperKitConfig(
                model: model.modelId,
                downloadBase: Self.modelDirectory,
                verbose: false,
                prewarm: true
            )

            whisperKit = try await WhisperKit(config)
            currentModel = model
        } catch {
            throw WhisperKitError.modelLoadFailed(error.localizedDescription)
        }
    }

    func transcribe(audioData: [Float], language: String = "en") async throws -> String {
        guard let whisperKit = whisperKit else {
            throw WhisperKitError.modelNotLoaded
        }

        do {
            let options = DecodingOptions(
                task: .transcribe,
                language: language,
                temperature: 0.0,
                temperatureFallbackCount: 3,
                sampleLength: 224,
                usePrefillPrompt: true,
                skipSpecialTokens: true,
                withoutTimestamps: true,
                clipTimestamps: [],
                promptTokens: nil,
                prefixTokens: nil,
                suppressBlank: true,
                supressTokens: nil,
                compressionRatioThreshold: 2.4,
                logProbThreshold: -1.0,
                firstTokenLogProbThreshold: -1.5,
                noSpeechThreshold: 0.6
            )

            let results = try await whisperKit.transcribe(
                audioArray: audioData,
                decodeOptions: options,
                callback: nil
            )

            // Combine all segments
            let transcription = results
                .compactMap { $0.text }
                .joined(separator: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            return transcription
        } catch {
            throw WhisperKitError.transcriptionFailed(error.localizedDescription)
        }
    }

    func isModelLoaded() -> Bool {
        whisperKit != nil
    }
}
