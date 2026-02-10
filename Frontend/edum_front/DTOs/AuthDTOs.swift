//
//  AuthDTOs.swift
//  edum_front
//

import Foundation

// MARK: - POST /auth/register

struct RegisterRequest: Encodable {
    let email: String
    let password: String
    let fullName: String
    let birthDate: String  // Format: "YYYY-MM-DD"
    let grade: String?
    
    /// Creates a RegisterRequest with proper date formatting
    /// - Parameters:
    ///   - email: User email
    ///   - password: Password (8-64 chars, 1 uppercase, 1 digit)
    ///   - fullName: User's full name
    ///   - birthDate: Date of birth
    ///   - grade: Optional grade (e.g., "7", "10")
    init(email: String, password: String, fullName: String, birthDate: Date, grade: String?) {
        self.email = email
        self.password = password
        self.fullName = fullName
        // Format as YYYY-MM-DD
        self.birthDate = birthDate.formatted(.iso8601.year().month().day().dateSeparator(.dash))
        self.grade = grade?.isEmpty == true ? nil : grade
    }
}

struct RegisterResponse: Decodable {
    let id: Int
    let email: String
    let fullName: String
    let role: String
}

// MARK: - POST /auth/login

struct LoginRequest: Encodable {
    let email: String
    let password: String
}

struct LoginResponse: Decodable {
    let accessToken: String
    let tokenType: String
}
