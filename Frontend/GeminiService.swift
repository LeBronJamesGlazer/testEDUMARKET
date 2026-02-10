import Foundation

struct Question: Codable, Identifiable, Hashable {
    var id: String { question }
    let question: String
    let options: [String]
    let correctAnswerIndex: Int
}

enum GeminiError: Error, LocalizedError {
    case invalidURL
    case noData
    case decodingError
    case rateLimitExceeded
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid API URL."
        case .noData:
            return "No data received from Gemini."
        case .decodingError:
            return "Failed to decode Gemini response."
        case .rateLimitExceeded:
            return "Rate limit exceeded."
        case .apiError(let msg):
            return msg
        }
    }
}

final class GeminiService {

    private let apiKey = ""
    private let baseURLString =
    "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent"

    func generateEntranceTest(
        for courses: [String],
        difficulty: String,
        age: Int?,
        grade: String?
    ) async throws -> [Question] {

        let maxRetries = 3
        var attempt = 0

        while attempt <= maxRetries {
            do {
                return try await performRequest(
                    for: courses,
                    difficulty: difficulty,
                    age: age,
                    grade: grade
                )
            } catch GeminiError.rateLimitExceeded {
                attempt += 1
                if attempt > maxRetries { break }
                let delay = UInt64(pow(2, Double(attempt))) * 1_000_000_000
                try await Task.sleep(nanoseconds: delay)
            } catch {
                print("❌ Gemini error:", error)
                break
            }
        }

        return generateFallbackTest(for: courses)
    }

    // MARK: - Core request (логика переписана, сигнатура сохранена)

    private func performRequest(
        for courses: [String],
        difficulty: String,
        age: Int?,
        grade: String?
    ) async throws -> [Question] {

        guard let url = URL(string: "\(baseURLString)?key=\(apiKey)") else {
            throw GeminiError.invalidURL
        }

        let prompt = """
        Generate 3 multiple choice questions.
        Subject: \(courses.joined(separator: ", "))
        Difficulty: \(difficulty)
        Return ONLY valid JSON array.
        No markdown. No explanations.

        Format:
        [{"question":"","options":["A","B","C","D"],"correctAnswerIndex":0}]
        """

        let requestBody: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": prompt]
                    ]
                ]
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)

        if let http = response as? HTTPURLResponse {
            if http.statusCode == 429 { throw GeminiError.rateLimitExceeded }
            if http.statusCode != 200 {
                let msg = String(data: data, encoding: .utf8) ?? ""
                throw GeminiError.apiError(msg)
            }
        }

        let text = try extractGeminiText(from: data)
        let jsonData = try extractJSONArray(from: text)

        return try JSONDecoder().decode([Question].self, from: jsonData)
    }

    // MARK: - Robust parsing

    private func extractGeminiText(from data: Data) throws -> String {

        struct GeminiResponse: Decodable {
            struct Candidate: Decodable {
                struct Content: Decodable {
                    struct Part: Decodable { let text: String }
                    let parts: [Part]
                }
                let content: Content?
            }
            let candidates: [Candidate]?
        }

        let decoded = try JSONDecoder().decode(GeminiResponse.self, from: data)

        guard
            let candidate = decoded.candidates?.first,
            let text = candidate.content?.parts.first?.text,
            !text.isEmpty
        else {
            throw GeminiError.noData
        }

        print("🧠 GEMINI RAW RESPONSE:\n\(text)\n")
        return text
    }

    /// Вытаскивает JSON даже если Gemini написал мусор вокруг
    private func extractJSONArray(from text: String) throws -> Data {

        guard
            let start = text.firstIndex(of: "["),
            let end = text.lastIndex(of: "]"),
            start < end
        else {
            throw GeminiError.decodingError
        }

        let jsonString = String(text[start...end])

        guard let data = jsonString.data(using: .utf8) else {
            throw GeminiError.decodingError
        }

        return data
    }

    // MARK: - Fallback (НЕ МЕНЯЛ)

    private func generateFallbackTest(for courses: [String]) -> [Question] {
        [
            Question(
                question: "Which concept is fundamental in \(courses.first ?? "this subject")?",
                options: ["Theory", "Guessing", "Luck", "Ignoring data"],
                correctAnswerIndex: 0
            ),
            Question(
                question: "Why is this subject important?",
                options: ["Entertainment", "Problem solving", "No reason", "Memorization"],
                correctAnswerIndex: 1
            ),
            Question(
                question: "Which skill is most related?",
                options: ["Critical thinking", "Sleeping", "Forgetting", "Repeating"],
                correctAnswerIndex: 0
            )
        ]
    }
}
