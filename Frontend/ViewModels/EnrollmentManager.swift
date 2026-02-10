//
//  EnrollmentManager.swift
//  edum_front
//

import Foundation
import Combine

@MainActor
class EnrollmentManager: ObservableObject {
    @Published var enrollments: [Enrollment] = []
    @Published var loadingState: LoadingState = .idle
    @Published var showError: Bool = false
    @Published var errorMessage: String = ""
    
    private let enrollmentService = EnrollmentService()
    private let appState = AppState.shared
    
    init() {
        enrollments = appState.enrollments
        
        if appState.isAuthenticated {
            Task { await loadEnrollments() }
        }
    }
    
    func loadEnrollments() async {
        loadingState = .loading
        
        do {
            let fetchedEnrollments = try await enrollmentService.getMyEnrollments()
            enrollments = fetchedEnrollments
            appState.updateEnrollments(fetchedEnrollments)
            loadingState = .success
        } catch let error as NetworkError {
            loadingState = .error(error.localizedDescription)
            showError(message: error.localizedDescription)
        } catch {
            loadingState = .error(error.localizedDescription)
            showError(message: "Failed to load enrollments")
        }
    }
    
    func enroll(courseId: Int, courseTitle: String) async -> Bool {
        guard appState.canEnroll else {
            showError(message: "Please subscribe to enroll in courses")
            return false
        }
        
        guard !isEnrolled(courseId: courseId) else {
            return true
        }
        
        loadingState = .loading
        
        do {
            let response = try await enrollmentService.enroll(courseId: courseId)
            
            await loadEnrollments()
            
            loadingState = .success
            Logger.logUserAction(.enrollInCourse(title: courseTitle))
            
            return response.enrollmentStatus == .active
        } catch let error as NetworkError {
            loadingState = .error(error.localizedDescription)
            
            switch error {
            case .unauthorized:
                // Session expired - clear state and redirect to login
                appState.clearUser()
                TokenManager.shared.clearToken()
                showError(message: "Session expired. Please login again.")
            case .forbidden:
                showError(message: "No active subscription. Please subscribe first.")
            case .conflict(let message):
                // Already enrolled
                showError(message: message ?? "You are already enrolled in this course.")
                await loadEnrollments() // Refresh to show current state
                return true // Consider it successful since already enrolled
            case .notFound:
                showError(message: "Course not found.")
            default:
                showError(message: error.localizedDescription)
            }
            return false
        } catch {
            loadingState = .error(error.localizedDescription)
            showError(message: "Enrollment failed")
            return false
        }
    }
    
    func cancelEnrollment(enrollmentId: Int, courseTitle: String) async -> Bool {
        loadingState = .loading
        
        do {
            try await enrollmentService.cancelEnrollment(enrollmentId: enrollmentId)
            
            await loadEnrollments()
            
            loadingState = .success
            Logger.logUserAction(.dropCourse(title: courseTitle))
            
            return true
        } catch {
            loadingState = .error(error.localizedDescription)
            showError(message: "Failed to cancel enrollment")
            return false
        }
    }
    
    func isEnrolled(courseId: Int) -> Bool {
        enrollments.contains { $0.course.id == courseId && $0.isActive }
    }
    
    func getEnrollmentId(for courseId: Int) -> Int? {
        enrollments.first { $0.course.id == courseId }?.id
    }
    
    var activeEnrollments: [Enrollment] {
        enrollments.filter { $0.isActive }
    }
    
    var completedEnrollments: [Enrollment] {
        enrollments.filter { $0.enrollmentStatus == .completed }
    }
    
    private func showError(message: String) {
        errorMessage = message
        showError = true
    }
    
    func dismissError() {
        showError = false
        errorMessage = ""
    }
}
