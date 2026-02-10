//
//  AIGenerateQuizViewModel.swift
//  edum_front
//
//  ViewModel for AI Quiz Generation
//

import Foundation
import SwiftUI
import Combine

@MainActor
class AIGenerateQuizViewModel: ObservableObject {
    @Published var type: AssessmentType = .quiz
    @Published var questionsCount: Int = 5
    
    @Published var loadingState: LoadingState = .idle
    @Published var errorMessage: String?
    
    private let service = AIService()
    
    func generate(lessonId: Int) async -> Bool {
        loadingState = .loading
        errorMessage = nil
        
        do {
            try await service.generateQuiz(
                lessonId: lessonId,
                type: type.rawValue,
                questionsCount: questionsCount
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
                     errorMessage = msg ?? "Quiz already exists or conflict error."
                 case .serverError(_, let msg):
                     errorMessage = msg ?? "AI generation failed, please try again."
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
