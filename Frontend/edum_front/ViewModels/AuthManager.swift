//
//  AuthManager.swift
//  edum_front
//
//  Authentication ViewModel
//

import Foundation
import SwiftUI
import Combine

@MainActor
class AuthManager: ObservableObject {
    // Mirror AppState for Views
    @Published var authState: AuthState = .unauthenticated
    
    // UI State
    @Published var loadingState: LoadingState = .idle
    @Published var showError: Bool = false
    @Published var errorMessage: String = ""
    
    private let authService = AuthService()
    private let appState = AppState.shared
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        // Bind to AppState (Single Source of Truth)
        appState.$authState
            .assign(to: \.authState, on: self)
            .store(in: &cancellables)
    }
    
    // MARK: - Login
    
    func login(email: String, password: String) async {
        guard !email.isEmpty, !password.isEmpty else {
            showError(message: "Please fill in all fields")
            return
        }
        
        loadingState = .loading
        
        do {
            // 1. Perform Network Login
            let user = try await authService.login(email: email, password: password)
            
            // 2. Update Global State (This triggers UI transition via bindings)
            appState.setUser(user)
            
            loadingState = .success
            
        } catch let error as NetworkError {
            loadingState = .error(error.localizedDescription)
            showError(message: error.localizedDescription)
            Logger.logAuth(event: .loginFailed(error: error.localizedDescription))
        } catch {
            loadingState = .error(error.localizedDescription)
            showError(message: "Login failed. Please try again.")
            Logger.logAuth(event: .loginFailed(error: error.localizedDescription))
        }
    }
    
    // MARK: - Register
    
    func register(
        fullName: String,
        email: String,
        password: String,
        birthDate: Date,
        grade: String?
    ) async {
        // Validate required fields
        guard !fullName.isEmpty else {
            showError(message: "Please enter your full name")
            return
        }
        
        guard !email.isEmpty else {
            showError(message: "Please enter your email")
            return
        }
        
        guard isValidEmail(email) else {
            showError(message: "Please enter a valid email address")
            return
        }
        
        guard !password.isEmpty else {
            showError(message: "Please enter a password")
            return
        }
        
        // Password validation per backend: 8-64 chars, 1 uppercase, 1 digit
        guard isValidPassword(password) else {
            showError(message: "Password must be 8-64 characters with at least 1 uppercase letter and 1 digit")
            return
        }
        
        // Validate birthDate is reasonable
        guard isValidBirthDate(birthDate) else {
            showError(message: "Please enter a valid birth date")
            return
        }
        
        loadingState = .loading
        
        do {
            _ = try await authService.register(
                email: email,
                password: password,
                fullName: fullName,
                birthDate: birthDate,
                grade: grade
            )
            
            // Auto-login after registration
            let user = try await authService.login(email: email, password: password)
            
            appState.setUser(user)
            loadingState = .success
            
        } catch let error as NetworkError {
            loadingState = .error(error.localizedDescription)
            showError(message: error.localizedDescription)
        } catch {
            loadingState = .error(error.localizedDescription)
            showError(message: "Registration failed. Please try again.")
        }
    }
    
    // MARK: - Logout
    
    func logout() {
        loadingState = .idle
        appState.clearUser()
        Logger.logAuth(event: .logout)
    }
    
    // MARK: - Validation Helpers
    
    private func isValidPassword(_ password: String) -> Bool {
        guard password.count >= 8 && password.count <= 64 else { return false }
        let hasUppercase = password.range(of: "[A-Z]", options: .regularExpression) != nil
        let hasDigit = password.range(of: "[0-9]", options: .regularExpression) != nil
        return hasUppercase && hasDigit
    }
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"
        return email.range(of: emailRegex, options: .regularExpression) != nil
    }
    
    private func isValidBirthDate(_ date: Date) -> Bool {
        let now = Date()
        let calendar = Calendar.current
        
        // Not in the future
        guard date <= now else { return false }
        
        // Not more than 120 years ago
        guard let minDate = calendar.date(byAdding: .year, value: -120, to: now) else { return false }
        guard date >= minDate else { return false }
        
        // At least 1 year old (reasonable minimum)
        guard let maxDate = calendar.date(byAdding: .year, value: -1, to: now) else { return false }
        guard date <= maxDate else { return false }
        
        return true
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
