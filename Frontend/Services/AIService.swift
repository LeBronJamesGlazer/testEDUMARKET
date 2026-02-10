//
//  AIService.swift
//  edum_front
//
//  Service for AI Generation endpoints - MUST match backend API documentation
//

import Foundation

struct AIService {
    private let client = APIClient.shared
    
    // MARK: - Quiz Config (Shared Object)
    
    /// Nested quiz configuration object per API docs
    struct QuizConfig: Encodable {
        let questionsCount: Int?
        let type: String?
        
        enum CodingKeys: String, CodingKey {
            case questionsCount = "questions_count"
            case type
        }
    }
    
    // MARK: - AI Lesson Generation
    
    /// Request body for POST /api/v1/ai/generate/lesson
    /// Per docs: quiz_config is optional nested object when include_quiz is true
    struct GenerateLessonRequest: Encodable {
        let courseId: Int
        let topic: String
        let type: String // ARTICLE, VIDEO (UPPERCASE)
        let includeQuiz: Bool
        let quizConfig: QuizConfig?
        
        enum CodingKeys: String, CodingKey {
            case courseId = "course_id"
            case topic
            case type
            case includeQuiz = "include_quiz"
            case quizConfig = "quiz_config"
        }
    }
    
    func generateLesson(
        courseId: Int,
        topic: String,
        contentType: String,
        includeQuiz: Bool,
        questionsCount: Int? = nil,
        quizType: String? = nil
    ) async throws {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        // Build quiz_config only if includeQuiz is true
        let quizConfig: QuizConfig? = includeQuiz ? QuizConfig(
            questionsCount: questionsCount,
            type: quizType
        ) : nil
        
        let request = GenerateLessonRequest(
            courseId: courseId,
            topic: topic,
            type: contentType.uppercased(), // Ensure UPPERCASE per docs
            includeQuiz: includeQuiz,
            quizConfig: quizConfig
        )
        
        try await client.post(
            path: "/ai/generate/lesson",
            body: request,
            headers: headers,
            customSession: AIURLSession.shared
        )
    }
    
    // MARK: - AI Quiz Generation
    
    /// Request body for POST /api/v1/ai/generate/quiz
    /// Per docs: quiz_config is REQUIRED as a nested object
    struct GenerateQuizRequest: Encodable {
        let lessonId: Int
        let quizConfig: QuizConfig
        let topicContext: String?
        
        enum CodingKeys: String, CodingKey {
            case lessonId = "lesson_id"
            case quizConfig = "quiz_config"
            case topicContext = "topic_context"
        }
    }
    
    func generateQuiz(
        lessonId: Int,
        type: String,
        questionsCount: Int,
        topicContext: String? = nil
    ) async throws {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        // quiz_config is REQUIRED for quiz generation per API docs
        let quizConfig = QuizConfig(
            questionsCount: questionsCount,
            type: type.uppercased() // Ensure UPPERCASE
        )
        
        let request = GenerateQuizRequest(
            lessonId: lessonId,
            quizConfig: quizConfig,
            topicContext: topicContext
        )
        
        try await client.post(
            path: "/ai/generate/quiz",
            body: request,
            headers: headers,
            customSession: AIURLSession.shared
        )
    }
}

final class AIURLSession {
    static let shared: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 300   // 5 minutes
        config.timeoutIntervalForResource = 300  // 5 minutes
        return URLSession(configuration: config)
    }()
}

