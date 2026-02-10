//
//  AIGenerateLessonViewModel.swift
//  edum_front
//
//  ViewModel for AI Lesson Generation
//

import Foundation
import SwiftUI
import Combine

@MainActor
class AIGenerateLessonViewModel: ObservableObject {
    @Published var topic: String = ""
    @Published var contentType: ContentType = .article
    @Published var includeQuiz: Bool = false
    @Published var questionsCount: Int = 5
    @Published var quizType: AssessmentType = .quiz
    
    @Published var loadingState: LoadingState = .idle
    @Published var errorMessage: String?
    
    private let service = AIService()
    
    func generate(courseId: Int) async -> Bool {
        guard !topic.isEmpty else { return false }
        
        loadingState = .loading
        errorMessage = nil
        
        do {
            try await service.generateLesson(
                courseId: courseId,
                topic: topic,
                contentType: contentType.rawValue, // "ARTICLE" or "VIDEO" (assuming uppercase based on model)
                includeQuiz: includeQuiz,
                questionsCount: includeQuiz ? questionsCount : nil,
                quizType: includeQuiz ? quizType.rawValue : nil
            )
            loadingState = .success
            return true
        } catch {
            if let networkError = error as? NetworkError {
                 switch networkError {
                 case .unauthorized:
                     errorMessage = "Please login again."
                 case .forbidden:
                     errorMessage = "You don't have permission to do this."
                 case .conflict(let msg):
                     errorMessage = msg ?? "Conflict error."
                 case .serverError(_, let msg):
                     errorMessage = msg ?? "AI generation failed, please try again." // 500
                 default:
                     errorMessage = error.localizedDescription
                 }
            } else {
                 errorMessage = error.localizedDescription
            }
            loadingState = .error(errorMessage ?? "Unknown error")
            return false
        }
    }
}
