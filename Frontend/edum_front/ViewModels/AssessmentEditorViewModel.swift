//
//  AssessmentEditorViewModel.swift
//  edum_front
//
//  Manages assessment and questions
//

import Foundation
import SwiftUI
import Combine

@MainActor
class AssessmentEditorViewModel: ObservableObject {
    @Published var assessment: Assessment?
    @Published var questions: [ProviderAssessmentQuestion] = []
    @Published var loadingState: LoadingState = .idle
    
    private let service = AssessmentService()
    
    // Create or Update Assessment
    func saveAssessment(
        courseId: Int,
        lessonId: Int?,
        currentAssessment: Assessment?,
        title: String,
        type: String,
        maxScore: Int
    ) async -> Bool {
        loadingState = .loading
        do {
            if let existing = currentAssessment {
                let updated = try await service.updateAssessment(
                    id: existing.id,
                    title: title,
                    maxScore: maxScore
                )
                self.assessment = updated
            } else {
                let created = try await service.createAssessment(
                    courseId: courseId,
                    lessonId: lessonId,
                    title: title,
                    type: type,
                    maxScore: maxScore
                )
                self.assessment = created
            }
            loadingState = .success
            return true
        } catch {
            loadingState = .error(error.localizedDescription)
            return false
        }
    }
    
    func loadQuestions() async {
        guard let id = assessment?.id else { return }
        loadingState = .loading
        do {
            let items = try await service.getProviderQuestions(assessmentId: id)
            self.questions = items.sorted { $0.orderIndex < $1.orderIndex }
            loadingState = .success
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
    
    func deleteQuestion(id: Int) async {
        do {
            try await service.deleteQuestion(id: id)
            await loadQuestions()
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
}
