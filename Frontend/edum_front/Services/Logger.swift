//
//  Logger.swift
//  edum_front
//
//  Created by Казбек Ахметов on 02.02.2026.
//

import Foundation
import os.log

// MARK: - Logger
/// Centralized logging utility for debugging and production monitoring
enum Logger {
    
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.edum.app"
    
    private static let apiLogger = os.Logger(subsystem: subsystem, category: "API")
    private static let authLogger = os.Logger(subsystem: subsystem, category: "Auth")
    private static let userActionLogger = os.Logger(subsystem: subsystem, category: "UserAction")
    
    // MARK: - API Logging
    
    /// Log an outgoing API request
    static func logRequest(method: String, path: String) {
        apiLogger.info("📤 \(method) \(path)")
    }
    
    /// Log an API response
    static func logResponse(path: String, statusCode: Int, success: Bool, error: Error? = nil) {
        if success {
            apiLogger.info("📥 \(path) → \(statusCode) ✓")
        } else if let error = error {
            apiLogger.error("📥 \(path) → FAILED: \(error.localizedDescription)")
        } else {
            apiLogger.error("📥 \(path) → \(statusCode) ✗")
        }
    }
    
    // MARK: - Auth Logging
    
    /// Log authentication events
    static func logAuth(event: AuthEvent) {
        switch event {
        case .loginStarted(let email):
            authLogger.info("🔐 Login started for: \(email)")
        case .loginSuccess(let email):
            authLogger.info("✅ Login successful: \(email)")
        case .loginFailed(let error):
            authLogger.error("❌ Login failed: \(error)")
        case .logout:
            authLogger.info("🚪 User logged out")
        case .tokenStored:
            authLogger.debug("🔑 Token stored")
        case .tokenCleared:
            authLogger.debug("🗑️ Token cleared")
        case .sessionRestored:
            authLogger.info("♻️ Session restored from stored token")
        case .sessionExpired:
            authLogger.warning("⚠️ Session expired")
        case .authStateChanged(let state):
            authLogger.info("🔄 Auth State Changed: \(state)")
        }
    }
    
    // MARK: - User Action Logging
    
    /// Log critical user actions
    static func logUserAction(_ action: UserAction) {
        switch action {
        case .enrollInCourse(let courseTitle):
            userActionLogger.info("📚 Enrolled in course: \(courseTitle)")
        case .dropCourse(let courseTitle):
            userActionLogger.info("📤 Dropped course: \(courseTitle)")
        case .submitFeedback(let courseTitle, let rating):
            userActionLogger.info("⭐ Feedback submitted for \(courseTitle): \(rating)/5")
        case .viewCourse(let courseTitle):
            userActionLogger.debug("👁️ Viewing course: \(courseTitle)")
        }
    }
}

// MARK: - Auth Events
enum AuthEvent {
    case loginStarted(email: String)
    case loginSuccess(email: String)
    case loginFailed(error: String)
    case logout
    case tokenStored
    case tokenCleared
    case sessionRestored
    case sessionExpired
    case authStateChanged(state: String)
}

// MARK: - User Actions
enum UserAction {
    case enrollInCourse(title: String)
    case dropCourse(title: String)
    case submitFeedback(courseTitle: String, rating: Int)
    case viewCourse(title: String)
}
