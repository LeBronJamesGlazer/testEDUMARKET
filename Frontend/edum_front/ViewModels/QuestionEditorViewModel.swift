//
//  QuestionEditorViewModel.swift
//  edum_front
//
//  Manages question and options
//

import Foundation
import SwiftUI
import Combine

@MainActor
class QuestionEditorViewModel: ObservableObject {
    @Published var question: ProviderAssessmentQuestion?

    @Published var loadingState: LoadingState = .idle
    
    private let service = AssessmentService()
    
    // ... saveQuestion ...

    var assessmentId: Int?

    func saveQuestion(
        assessmentId: Int,
        question: ProviderAssessmentQuestion?,
        text: String,
        explanation: String
    ) async -> Bool {
        self.assessmentId = assessmentId
        loadingState = .loading
        do {
            if let existing = question {
                let updated = try await service.updateQuestion(
                    id: existing.id,
                    text: text,
                    explanation: explanation
                )
                self.question = updated
            } else {
                let created = try await service.createQuestion(
                    assessmentId: assessmentId,
                    text: text,
                    explanation: explanation
                )
                self.question = created
            }
            loadingState = .success
            return true
        } catch {
            if let networkError = error as? NetworkError {
                switch networkError {
                case .conflict:
                    loadingState = .error("Unable to create question. Please try again.")
                case .badRequest(let message):
                    loadingState = .error(message ?? "Validation error. Please check your input.")
                default:
                    loadingState = .error(error.localizedDescription)
                }
            } else {
                 loadingState = .error(error.localizedDescription)
            }
            return false
        }
    }
}
