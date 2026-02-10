//
//  FeedbackViewModel.swift
//  edum_front
//
//  Review/Feedback ViewModel
//

import Foundation
import Combine

// MARK: - Feedback ViewModel
@MainActor
class FeedbackViewModel: ObservableObject {
    @Published var rating: Int = 0
    @Published var comment: String = ""
    @Published var showingConfirmation: Bool = false
    @Published var loadingState: LoadingState = .idle
    @Published var showError: Bool = false
    @Published var errorMessage: String = ""
    
    let courseId: Int
    let courseTitle: String
    
    private let reviewService = ReviewService()
    private let appState = AppState.shared
    
    init(courseId: Int, courseTitle: String) {
        self.courseId = courseId
        self.courseTitle = courseTitle
    }
    
    var canSubmit: Bool {
        rating >= 1 && rating <= 5 && !comment.isEmpty && !loadingState.isLoading
    }
    
    var canReview: Bool {
        appState.canReviewCourse(courseId: courseId)
    }
    
    // MARK: - Submit to API
    
    func submit() async -> Bool {
        guard canSubmit else { return false }
        
        loadingState = .loading
        
        do {
            _ = try await reviewService.createReview(
                courseId: courseId,
                rating: rating,
                comment: comment
            )
            
            loadingState = .success
            showingConfirmation = true
            
            return true
        } catch let error as NetworkError {
            loadingState = .error(error.localizedDescription)
            showError(message: error.localizedDescription)
            return false
        } catch {
            loadingState = .error(error.localizedDescription)
            showError(message: "Failed to submit review")
            return false
        }
    }
    
    // MARK: - Reset
    
    func reset() {
        rating = 0
        comment = ""
        loadingState = .idle
    }
    
    // MARK: - Error Handling
    
    private func showError(message: String) {
        errorMessage = message
        showError = true
    }
    
    func dismissError() {
        showError = false
        errorMessage = ""
    }
}
