//
//  AppState.swift
//  edum_front
//
//  Global State Management with Strict Auth Flow
//

import Foundation
import SwiftUI
import Combine

enum LoadingState: Equatable {
    case idle
    case loading
    case success
    case error(String)
    
    var isLoading: Bool {
        self == .loading
    }
    
    var errorMessage: String? {
        if case .error(let message) = self {
            return message
        }
        return nil
    }
}

enum AuthState: Equatable {
    case loading
    case unauthenticated
    case authenticated(User)
    
    var description: String {
        switch self {
        case .loading: return "Loading"
        case .unauthenticated: return "Unauthenticated"
        case .authenticated(let user): return "Authenticated (\(user.email))"
        }
    }
    
    static func == (lhs: AuthState, rhs: AuthState) -> Bool {
        switch (lhs, rhs) {
        case (.loading, .loading):
            return true
        case (.unauthenticated, .unauthenticated):
            return true
        case (.authenticated, .authenticated):
            return true
        default:
            return false
        }
    }
}

@MainActor
class AppState: ObservableObject {
    static let shared = AppState()
    
    // Auth State: Single Source of Truth
    @Published private(set) var authState: AuthState = .unauthenticated {
        didSet {
            // Log state changes, but avoid duplicates
            if oldValue != authState {
                Logger.logAuth(event: .authStateChanged(state: authState.description))
            }
        }
    }
    
    // Only exposed getter for convenience
    var currentUser: User? {
        if case .authenticated(let user) = authState {
            return user
        }
        return nil
    }
    
    var isAuthenticated: Bool {
        if case .authenticated = authState {
            return true
        }
        return false
    }

    // Other Global Data
    @Published var subscription: Subscription?
    @Published var enrollments: [Enrollment] = []
    
    private init() {
        // 1. Initial State Check (Synchronous)
        if TokenManager.shared.isAuthenticated {
            Logger.logAuth(event: .sessionRestored) // Log start of restoration
            authState = .loading
        } else {
            authState = .unauthenticated
        }
        
        // 2. Async Validation
        Task {
            await checkAuthStatus()
        }
    }
    
    // MARK: - public State Mutators
    
    func setUser(_ user: User) {
        authState = .authenticated(user)
        Task {
            await loadSubscription()
            await loadEnrollments()
        }
    }
    
    func clearUser() {
        authState = .unauthenticated
        subscription = nil
        enrollments = []
        TokenManager.shared.clearToken()
    }
    
    func updateSubscription(_ sub: Subscription?) {
        subscription = sub
    }
    
    var hasActiveSubscription: Bool {
        guard let sub = subscription else { return false }
        return sub.isActive && !sub.hasExpired
    }
    
    var canEnroll: Bool {
        hasActiveSubscription
    }
    
    func updateEnrollments(_ newEnrollments: [Enrollment]) {
        enrollments = newEnrollments
    }
    
    func isEnrolled(courseId: Int) -> Bool {
        enrollments.contains { $0.course.id == courseId && $0.isActive }
    }
    
    func getEnrollmentId(for courseId: Int) -> Int? {
        enrollments.first { $0.course.id == courseId }?.id
    }
    
    var canWriteReview: Bool {
        currentUser?.isStudent == true && hasActiveSubscription
    }
    
    var canCreateCourse: Bool {
        currentUser?.canCreateCourse == true
    }
    
    var canCreateProvider: Bool {
        currentUser?.canCreateProvider == true
    }
    
    func canReviewCourse(courseId: Int) -> Bool {
        canWriteReview && isEnrolled(courseId: courseId)
    }
    
    // MARK: - Internal Logic
    
    func refreshProfile() async {
        await checkAuthStatus()
    }
    
    private func checkAuthStatus() async {
        // If we started as .unauthenticated, nothing to do
        guard authState == .loading else { return }
        
        // Double check token existence
        guard TokenManager.shared.isAuthenticated else {
            authState = .unauthenticated
            return
        }
        
        do {
            let authService = AuthService()
            let user = try await authService.getMe()
            // Success
            authState = .authenticated(user)
            
            // Load associated data
            await loadSubscription()
            await loadEnrollments()
        } catch {
            // Failure -> Unauthenticated
            Logger.logAuth(event: .sessionExpired)
            TokenManager.shared.clearToken()
            authState = .unauthenticated
        }
    }
    
    private func loadSubscription() async {
        do {
            let subscriptionService = SubscriptionService()
            let sub = try await subscriptionService.getMySubscription()
            subscription = sub
        } catch {
            subscription = nil
        }
    }
    
    private func loadEnrollments() async {
        do {
            let enrollmentService = EnrollmentService()
            let enrs = try await enrollmentService.getMyEnrollments()
            enrollments = enrs
        } catch {
            enrollments = []
        }
    }
}
