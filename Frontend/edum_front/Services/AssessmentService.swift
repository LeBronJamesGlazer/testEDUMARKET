//
//  AssessmentService.swift
//  edum_front
//

import Foundation

struct AssessmentService {
    private let client = APIClient.shared
    
    func getCourseAssessments(courseId: Int) async throws -> [Assessment] {
        let assessments: [Assessment] = try await client.get(
            path: "/courses/\(courseId)/assessments"
        )
        return assessments
    }
    
    func getAssessmentResult(assessmentId: Int) async throws -> AssessmentFinalResult {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        return try await client.get(
            path: "/assessments/\(assessmentId)/result",
            headers: headers
        )
    }
    
    func getAssessmentQuestions(assessmentId: Int) async throws -> AssessmentQuestionsResponse {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        let response: AssessmentQuestionsResponse = try await client.get(
            path: "/assessments/\(assessmentId)/questions",
            headers: headers
        )
        
        return response
    }
    
    func submitAnswers(assessmentId: Int, answers: [SubmitAnswerItem]) async throws -> AssessmentFinalResult {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        let request = SubmitAnswersRequest(answers: answers)
        
        let response: AssessmentFinalResult = try await client.post(
            path: "/assessments/\(assessmentId)/answers",
            body: request,
            headers: headers
        )
        
        return response
    }
    // MARK: - Assessment Management
    
    func createAssessment(
        courseId: Int,
        lessonId: Int?,
        title: String,
        type: String, // QUIZ, TEST, EXAM
        maxScore: Int
    ) async throws -> Assessment {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        
        struct CreateAssessmentRequest: Encodable {
            let courseId: Int
            let title: String
            let type: String
            let maxScore: Int
            let lessonId: Int?
        }
        
        let request = CreateAssessmentRequest(
            courseId: courseId,
            title: title,
            type: type,
            maxScore: maxScore,
            lessonId: lessonId
        )
        
        return try await client.post(
            path: "/courses/\(courseId)/assessments",
            body: request,
            headers: headers
        )
    }
    
    func updateAssessment(
        id: Int,
        title: String?,
        maxScore: Int?
    ) async throws -> Assessment {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        
        struct UpdateAssessmentRequest: Encodable {
            let title: String?
            let maxScore: Int?
        }
        
        let request = UpdateAssessmentRequest(title: title, maxScore: maxScore)
        
        return try await client.put(
            path: "/assessments/\(id)",
            body: request,
            headers: headers
        )
    }
    
    func deleteAssessment(id: Int) async throws {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        try await client.delete(
            path: "/assessments/\(id)",
            headers: headers
        )
    }
    
    // MARK: - Question Management
    
    func createQuestion(
        assessmentId: Int,
        text: String,
        explanation: String?
    ) async throws -> ProviderAssessmentQuestion {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        
        struct CreateQuestionRequest: Encodable {
            let questionText: String
            let explanation: String?
            let generatedByAi: Bool
        }
        
        let request = CreateQuestionRequest(
            questionText: text,
            explanation: explanation,
            generatedByAi: false
        )
        
        return try await client.post(
            path: "/assessments/\(assessmentId)/questions",
            body: request,
            headers: headers
        )
    }
    
    func updateQuestion(
        id: Int,
        text: String?,
        explanation: String?
    ) async throws -> ProviderAssessmentQuestion {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        
        struct UpdateQuestionRequest: Encodable {
            let question_text: String?
            let explanation: String?
        }
        
        let request = UpdateQuestionRequest(
            question_text: text,
            explanation: explanation
        )
        
        return try await client.put(
            path: "/questions/\(id)",
            body: request,
            headers: headers
        )
    }
    
    func deleteQuestion(id: Int) async throws {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        try await client.delete(
            path: "/questions/\(id)",
            headers: headers
        )
    }
    
    // MARK: - Option Management
    
    func createOption(
        questionId: Int,
        text: String,
        isCorrect: Bool
    ) async throws -> ProviderOption {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        
        struct CreateOptionRequest: Encodable {
            let answer_text: String
            let isCorrect: Bool
        }
        
        let request = CreateOptionRequest(answer_text: text, isCorrect: isCorrect)
        
        return try await client.post(
            path: "/questions/\(questionId)/options",
            body: request,
            headers: headers
        )
    }
    
    func updateOption(
        id: Int,
        text: String?,
        isCorrect: Bool?
    ) async throws -> ProviderOption {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        
        struct UpdateOptionRequest: Encodable {
            let answer_text: String?
            let isCorrect: Bool?
        }
        
        let request = UpdateOptionRequest(answer_text: text, isCorrect: isCorrect)
        
        return try await client.put(
            path: "/options/\(id)",
            body: request,
            headers: headers
        )
    }
    
    func deleteOption(id: Int) async throws {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        try await client.delete(
            path: "/options/\(id)",
            headers: headers
        )
    }
    
    /// GET /questions/{id} — Single source of truth for question details + options
    func getQuestion(id: Int) async throws -> ProviderAssessmentQuestion {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        return try await client.get(
            path: "/questions/\(id)",
            headers: headers
        )
    }
    
    func getProviderQuestions(assessmentId: Int) async throws -> [ProviderAssessmentQuestion] {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }

        struct Response: Decodable {
            let questions: [ProviderAssessmentQuestion]
        }
        let response: Response = try await client.get(
            path: "/assessments/\(assessmentId)/questions",
            headers: headers
        )
        return response.questions
    }
    

}
