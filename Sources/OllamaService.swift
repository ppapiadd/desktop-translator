import Foundation

class OllamaService {
    var model = "qwen3:14b"
    private let baseURL = "http://127.0.0.1:11434"

    private struct GenerateRequest: Encodable {
        let model: String
        let prompt: String
        let stream: Bool
        init(model: String, prompt: String, stream: Bool = false) {
            self.model = model
            self.prompt = prompt
            self.stream = stream
        }
    }

    private struct GenerateResponse: Decodable {
        let response: String
        let done: Bool
    }

    enum TranslationMode {
        case translate
        case dictionary
    }

    // MARK: - Streaming Translation

    func translateStream(_ text: String, onChunk: @escaping (String) -> Void) async throws -> String {
        let url = URL(string: "\(baseURL)/api/generate")!
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 120
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let prompt = """
        将以下英文翻译成中文。只输出中文翻译结果，不要思考过程，不要解释，不要其他内容。/no_think

        \(text)
        """
        req.httpBody = try JSONEncoder().encode(GenerateRequest(model: model, prompt: prompt, stream: true))

        var fullResponse = ""
        let (asyncBytes, response) = try await URLSession.shared.bytes(for: req)

        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            throw TranslatorError.httpError(http.statusCode)
        }

        for try await line in asyncBytes.lines {
            guard let data = line.data(using: .utf8),
                  let json = try? JSONDecoder().decode(GenerateResponse.self, from: data) else {
                continue
            }

            let chunk = cleanThinking(json.response)
            fullResponse += chunk
            onChunk(chunk)

            if json.done { break }
        }

        return fullResponse
    }

    // MARK: - Dictionary Mode

    func getDictionary(_ word: String) async throws -> DictionaryResult {
        let url = URL(string: "\(baseURL)/api/generate")!
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 60
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let prompt = """
        为单词 "\(word)" 提供以下信息，用 JSON 格式返回，不要其他内容：
        {
          "word": "单词",
          "phonetic": "音标（如 /wɜːrd/）",
          "definitions": [{"pos": "词性", "meaning": "含义"}],
          "examples": ["例句1", "例句2"]
        }
        /no_think
        """
        req.httpBody = try JSONEncoder().encode(GenerateRequest(model: model, prompt: prompt))

        let (data, response) = try await URLSession.shared.data(for: req)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            throw TranslatorError.httpError(http.statusCode)
        }

        let decoded = try JSONDecoder().decode(GenerateResponse.self, from: data)
        let jsonStr = extractJSON(from: decoded.response)

        do {
            return try JSONDecoder().decode(DictionaryResult.self, from: jsonStr.data(using: .utf8) ?? Data())
        } catch {
            DebugLog.log("Dictionary JSON parse failed: \(error)")
            return DictionaryResult(word: word, phonetic: "", definitions: [], examples: [])
        }
    }

    // MARK: - Helpers

    private func cleanThinking(_ text: String) -> String {
        var result = text
        if let regex = try? NSRegularExpression(pattern: "<think>[\\s\\S]*?</think>", options: .caseInsensitive) {
            let range = NSRange(result.startIndex..., in: result)
            result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: "")
        }
        if let endRange = result.range(of: "</think>") {
            result = String(result[endRange.upperBound...])
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func extractJSON(from text: String) -> String {
        guard let start = text.firstIndex(of: "{"),
              let end = text.lastIndex(of: "}") else {
            return text
        }
        return String(text[start...end])
    }
}

struct DictionaryResult: Decodable, Equatable {
    let word: String
    let phonetic: String
    let definitions: [Definition]
    let examples: [String]

    struct Definition: Decodable, Equatable {
        let pos: String
        let meaning: String
    }
}

enum TranslatorError: LocalizedError {
    case httpError(Int)
    case ollamaNotRunning

    var errorDescription: String? {
        switch self {
        case .httpError(let code): return "HTTP 错误 \(code)"
        case .ollamaNotRunning: return "Ollama 未运行"
        }
    }
}
