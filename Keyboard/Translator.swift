import Foundation

enum TranslationError: Error {
    case notSetUp, offline, busy, failed
}

/// Sends the text to your own server (the Server folder). No secret key is kept in the app.
struct Translator {
    private struct Request: Encodable { let text, from, to: String }
    private struct Reply: Decodable { let text: String }

    func translate(_ text: String, from: String, to: String) async throws -> String {
        guard let address = Bundle.main.object(forInfoDictionaryKey: "TranslateURL") as? String,
              !address.contains("YOUR-SERVER"),
              let url = URL(string: address) else { throw TranslationError.notSetUp }

        var request = URLRequest(url: url, timeoutInterval: 40)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(Request(text: text, from: from, to: to))

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw TranslationError.offline
        }
        switch (response as? HTTPURLResponse)?.statusCode {
        case 200: break
        case 429: throw TranslationError.busy
        default: throw TranslationError.failed
        }
        guard let reply = try? JSONDecoder().decode(Reply.self, from: data), !reply.text.isEmpty else {
            throw TranslationError.failed
        }
        return reply.text
    }
}
