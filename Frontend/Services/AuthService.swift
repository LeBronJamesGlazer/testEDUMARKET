//
//  AuthService.swift
//  edum_front
//

import Foundation

struct AuthService {
    private let client = APIClient.shared
    
    /// Register a new user
    /// - Parameters:
    ///   - email: Valid email address
    ///   - password: Password (8-64 chars, 1 uppercase, 1 digit)
    ///   - fullName: User's full name
    ///   - birthDate: Date of birth (required by backend)
    ///   - grade: Optional grade string
    func register(
        email: String,
        password: String,
        fullName: String,
        birthDate: Date,
        grade: String?
    ) async throws -> RegisterResponse {
        let request = RegisterRequest(
            email: email,
            password: password,
            fullName: fullName,
            birthDate: birthDate,
            grade: grade
        )
        
        let response: RegisterResponse = try await client.post(
            path: "/auth/register",
            body: request
        )
        
        return response
    }
    
    func login(email: String, password: String) async throws -> User {
        Logger.logAuth(event: .loginStarted(email: email))
        
        let request = LoginRequest(email: email, password: password)
        
        let response: LoginResponse = try await client.post(
            path: "/auth/login",
            body: request
        )
        
        TokenManager.shared.setToken(response.accessToken)
        
        let user = try await getMe()
        
        Logger.logAuth(event: .loginSuccess(email: email))
        
        return user
    }
    
    func getMe() async throws -> User {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        let user: User = try await client.get(
            path: "/auth/me",
            headers: headers
        )
        
        TokenManager.shared.setUserId(user.id)
        
        return user
    }
}
