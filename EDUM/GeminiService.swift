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
            return "Invalid API URL. Please check the configuration."
        case .noData:
            return "No data received from the AI service."
        case .decodingError:
            return "Failed to process the AI response. Please try again."
        case .rateLimitExceeded:
            return "You're moving too fast! Please wait a minute and try again."
        case .apiError(let message):
            return "AI Service Error: \(message)"
        }
    }
}

class GeminiService {
    private let apiKey = "AIzaSyAXLvHto0iSunxJ8pOhYRt0L9Cwgvg5VLE"
    // Switch to the newest 2.5 Flash model (fresh quota bucket)
    private let baseURLString = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent"
    
    func generateEntranceTest(for courses: [String], difficulty: String, age: Int?, grade: String?) async throws -> [Question] {
        let maxRetries = 3
        var currentRetry = 0
        
        while currentRetry <= maxRetries {
            do {
                return try await performRequest(for: courses, difficulty: difficulty, age: age, grade: grade)
            } catch GeminiError.rateLimitExceeded {
                if currentRetry == maxRetries {
                    print("Max retries reached. Using fallback.")
                    return generateFallbackTest(for: courses)
                }
                
                let delay = UInt64(pow(2.0, Double(currentRetry)) * 1_000_000_000) // 1s, 2s, 4s...
                print("Rate limit hit. Retrying in \(delay / 1_000_000_000) seconds...")
                try await Task.sleep(nanoseconds: delay)
                currentRetry += 1
            } catch {
                print("Non-retriable error: \(error). Using fallback.")
                return generateFallbackTest(for: courses)
            }
        }
        
        return generateFallbackTest(for: courses)
    }
    
    private func performRequest(for courses: [String], difficulty: String, age: Int?, grade: String?) async throws -> [Question] {
        let cleanKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: "\(baseURLString)?key=\(cleanKey)") else {
            throw GeminiError.invalidURL
        }
        
        // Dynamic prompt based on difficulty and demographics
        let difficultyInstruction: String
        switch difficulty {
        case "Advanced":
            difficultyInstruction = "VERY HARD. Complex problems requiring deep understanding."
        case "Intermediate":
            difficultyInstruction = "Standard level questions."
        default:
            difficultyInstruction = "Basic introductory questions. Simple definitions."
        }
        
        var userContext = ""
        if let age = age { userContext += "Age: \(age). " }
        if let grade = grade { userContext += "Grade: \(grade). " }
        
        // Minimal prompt to save tokens and reduce latency
        let prompt = """
        JSON API. 3 multiple-choice questions for: \(courses.joined(separator: ", ")).
        Level: \(difficulty). \(difficultyInstruction)
        \(userContext)
        Format: [{"question": "...", "options": ["A", "B", "C", "D"], "correctAnswerIndex": 0}]
        No markdown.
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
        
        if let httpResponse = response as? HTTPURLResponse {
            if httpResponse.statusCode == 429 {
                throw GeminiError.rateLimitExceeded
            }
            if httpResponse.statusCode != 200 {
                // Print error for debugging
                if let errText = String(data: data, encoding: .utf8) { print("API Error: \(errText)") }
                throw GeminiError.apiError("Status \(httpResponse.statusCode)")
            }
        }
        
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
        
        let geminiResponse = try JSONDecoder().decode(GeminiResponse.self, from: data)
        guard let text = geminiResponse.candidates?.first?.content?.parts.first?.text else {
            throw GeminiError.noData
        }
        
        guard let first = text.firstIndex(of: "["), let last = text.lastIndex(of: "]") else {
            throw GeminiError.decodingError
        }
        
        let jsonString = String(text[first...last])
        guard let jsonData = jsonString.data(using: .utf8) else { throw GeminiError.decodingError }
        
        return try JSONDecoder().decode([Question].self, from: jsonData)
    }
    
    private func generateFallbackTest(for courses: [String]) -> [Question] {
        return [
            Question(question: "Which of the following is a fundamental concept in \(courses.first ?? "Science")?",
                     options: ["Photosynthesis", "Gravity", "Mitochondria", "All of the above"],
                     correctAnswerIndex: 3),
            Question(question: "What is the primary method of study in this field?",
                     options: ["Observation", "Guessing", "Ignoring data", "None of these"],
                     correctAnswerIndex: 0),
            Question(question: "Why is \(courses.last ?? "Learning") important?",
                     options: ["It's fun", "It solves problems", "It's required", "It builds character"],
                     correctAnswerIndex: 1)
        ]
    }
}
