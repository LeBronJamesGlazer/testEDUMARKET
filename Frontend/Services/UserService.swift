//
//  UserService.swift
//  edum_front
//
//  User API service
//

import Foundation

// MARK: - User Service
/// Handles user-related API calls per backend specification
struct UserService {
    private let client = APIClient.shared
    
    // MARK: - Get User
    /// GET /users/{id}
    func getUser(id: Int) async throws -> User {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        let user: User = try await client.get(
            path: "/users/\(id)",
            headers: headers
        )
        return user
    }
    
    // MARK: - Update User
    /// PATCH /users/{id}
    /// Only sends fields that changed. NEVER sends email, role, or password.
    func updateUser(
        id: Int,
        fullName: String? = nil,
        birthDate: Date? = nil,
        grade: String? = nil
    ) async throws -> User {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        let request = UpdateUserRequest(
            fullName: fullName,
            birthDate: birthDate,
            grade: grade
        )
        
        let user: User = try await client.patch(
            path: "/users/\(id)",
            body: request,
            headers: headers
        )
        
        return user
    }
    
    // MARK: - Change Password
    /// POST /users/{id}/change-password
    /// User can only change their own password. Admins cannot change others' passwords.
    func changePassword(
        userId: Int,
        oldPassword: String,
        newPassword: String
    ) async throws -> ChangePasswordResponse {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        let request = ChangePasswordRequest(
            oldPassword: oldPassword,
            newPassword: newPassword
        )
        
        let response: ChangePasswordResponse = try await client.post(
            path: "/users/\(userId)/change-password",
            body: request,
            headers: headers
        )
        
        return response
    }
    
    // MARK: - Get User Enrollments
    /// GET /users/{id}/enrollments
    func getEnrollments(userId: Int) async throws -> [Enrollment] {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        let enrollments: [Enrollment] = try await client.get(
            path: "/users/\(userId)/enrollments",
            headers: headers
        )
        
        return enrollments
    }
    
    // MARK: - Get User Subscription
    /// GET /users/{id}/subscription
    func getSubscription(userId: Int) async throws -> Subscription {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        let subscription: Subscription = try await client.get(
            path: "/users/\(userId)/subscription",
            headers: headers
        )
        
        return subscription
    }
}

// MARK: - Request DTOs

/// Request for updating user profile
/// Properly formats date as "YYYY-MM-DD" for backend
struct UpdateUserRequest: Encodable {
    let fullName: String?
    let birthDate: String?
    let grade: String?
    
    init(fullName: String?, birthDate: Date?, grade: String?) {
        self.fullName = fullName
        
        if let date = birthDate {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            formatter.timeZone = TimeZone(identifier: "UTC")
            formatter.locale = Locale(identifier: "en_US_POSIX")
            let dateStr = formatter.string(from: date)
            self.birthDate = dateStr
            print("🛠️ [UpdateUserRequest] Formatted date: \(date) -> \(dateStr)")
        } else {
            self.birthDate = nil
        }
        
        self.grade = grade
    }
}

/// Request for changing password
struct ChangePasswordRequest: Encodable {
    let oldPassword: String
    let newPassword: String
    
    enum CodingKeys: String, CodingKey {
        case oldPassword = "old_password"
        case newPassword = "new_password"
    }
}

// MARK: - Response DTOs

/// Response from change-password endpoint
struct ChangePasswordResponse: Decodable {
    let ok: Bool
    let message: String
}

