import Foundation

// MARK: - Models

struct User: Codable {
    let id: Int?
    let email: String
    let full_name: String
    let age: Int?
    let grade: String?
    let role: String?
}

struct LoginResponse: Codable {
    let user: User
    let has_assessment: Bool
}

struct Provider: Codable, Identifiable {
    let id: Int
    let type: String // "tutor" or "school"
    let bio_short: String
    let location_city: String?
    let rating: Double
    let name: String?
    let latitude: Double?
    let longitude: Double?
}

struct Course: Codable, Identifiable {
    let id: Int
    let provider_id: Int
    let subject_id: Int
    let title: String
    let description: String
    let mode: String // "online" or "offline"
    let is_active: Bool
}

struct EnrollmentResponse: Codable {
    let status: String
    let enrollment_id: Int
}

struct StudentCourse: Codable, Identifiable {
    var id: Int { enrollment_id }
    let enrollment_id: Int
    let course: Course
}

struct ProviderMetadata: Codable {
    let provider_id: Int
    let full_bio: String
    let achievements: [String]
    let photos_urls: [String]
    let social_links: [String: String]
    let teaching_style_tags: [String]
}

struct Review: Codable, Identifiable {
    var id: String { String(timestamp) }
    let course_id: Int
    let student_id: Int
    let rating: Int
    let comment: String
    let timestamp: Double
}

enum BackendError: Error, LocalizedError {
    case invalidURL
    case requestFailed(String)
    case decodingError
    
    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid Backend URL"
        case .requestFailed(let msg): return "Server Error: \(msg)"
        case .decodingError: return "Failed to process data from server"
        }
    }
}

// MARK: - Service

class BackendService {
    static let shared = BackendService()
    // Using localhost for the simulator. 
    private let baseURL = "http://127.0.0.1:8000"
    
    // --- Auth ---
    
    func registerUser(email: String, fullName: String, password: String, age: Int?, grade: String?) async throws -> LoginResponse {
        guard let url = URL(string: "\(baseURL)/users/") else { throw BackendError.invalidURL }
        var body: [String: Any] = [
            "email": email,
            "full_name": fullName,
            "password_hash": password
        ]
        if let age = age { body["age"] = age }
        if let grade = grade { body["grade"] = grade }
        
        return try await performRequest(url: url, method: "POST", body: body)
    }
    
    func loginUser(email: String, password: String) async throws -> LoginResponse {
        guard let url = URL(string: "\(baseURL)/login/") else { throw BackendError.invalidURL }
        let body: [String: Any] = ["email": email, "password": password]
        return try await performRequest(url: url, method: "POST", body: body)
    }
    
    func updateUser(id: Int, age: Int?, grade: String?) async throws -> User {
        guard let url = URL(string: "\(baseURL)/users/\(id)") else { throw BackendError.invalidURL }
        var body: [String: Any] = [:]
        if let age = age { body["age"] = age }
        if let grade = grade { body["grade"] = grade }
        
        return try await performRequest(url: url, method: "PATCH", body: body)
    }
    
    func saveAssessment(userId: Int, score: Int, total: Int, difficulty: String) async throws {
        guard let url = URL(string: "\(baseURL)/results/") else { throw BackendError.invalidURL }
        let body: [String: Any] = [
            "user_id": userId, "score": score, "total_questions": total, "difficulty_level": difficulty
        ]
        // Use VoidResponse helper to handle empty body
        let _: String? = try await performRequest(url: url, method: "POST", body: body, allowEmptyResponse: true)
    }

    // --- Marketplace Methods ---

    func fetchCourses() async throws -> [Course] {
        guard let url = URL(string: "\(baseURL)/courses/") else { throw BackendError.invalidURL }
        return try await performRequest(url: url, method: "GET")
    }
    
    func fetchProviders(type: String? = nil) async throws -> [Provider] {
        var urlString = "\(baseURL)/providers/"
        if let type = type {
            urlString += "?type=\(type)"
        }
        guard let url = URL(string: urlString) else { throw BackendError.invalidURL }
        return try await performRequest(url: url, method: "GET")
    }
    
    func fetchProvider(id: Int) async throws -> Provider {
        guard let url = URL(string: "\(baseURL)/providers/\(id)") else { throw BackendError.invalidURL }
        return try await performRequest(url: url, method: "GET")
    }
    
    func fetchProviderMetadata(id: Int) async throws -> ProviderMetadata {
        guard let url = URL(string: "\(baseURL)/providers/\(id)/metadata") else { throw BackendError.invalidURL }
        return try await performRequest(url: url, method: "GET")
    }
    
    func enroll(studentId: Int, courseId: Int) async throws -> EnrollmentResponse {
        guard let url = URL(string: "\(baseURL)/enroll/") else { throw BackendError.invalidURL }
        let body: [String: Any] = ["student_id": studentId, "course_id": courseId]
        return try await performRequest(url: url, method: "POST", body: body)
    }
    
    func fetchMyCourses(userId: Int) async throws -> [StudentCourse] {
        guard let url = URL(string: "\(baseURL)/users/\(userId)/enrollments") else { throw BackendError.invalidURL }
        return try await performRequest(url: url, method: "GET")
    }
    
    func dropCourse(enrollmentId: Int) async throws {
        guard let url = URL(string: "\(baseURL)/drop-course/\(enrollmentId)") else { throw BackendError.invalidURL }
        let _: String? = try await performRequest(url: url, method: "POST", allowEmptyResponse: true) // Expecting JSON "status" but void is fine
    }
    
    // --- Reviews ---
    
    func fetchReviews(courseId: Int) async throws -> [Review] {
        guard let url = URL(string: "\(baseURL)/reviews/\(courseId)") else { throw BackendError.invalidURL }
        return try await performRequest(url: url, method: "GET")
    }
    
    func submitReview(courseId: Int, studentId: Int, rating: Int, comment: String) async throws {
        guard let url = URL(string: "\(baseURL)/reviews/") else { throw BackendError.invalidURL }
        let body: [String: Any] = [
            "course_id": courseId,
            "student_id": studentId,
            "rating": rating,
            "comment": comment
        ]
        let _: String? = try await performRequest(url: url, method: "POST", body: body, allowEmptyResponse: true)
    }

    // --- Helper ---
    
    private func performRequest<T: Decodable>(url: URL, method: String, body: [String: Any]? = nil, allowEmptyResponse: Bool = false) async throws -> T {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        if let body = body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BackendError.requestFailed("Network Error")
        }
        
        if !(200...299).contains(httpResponse.statusCode) {
             if let errJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                let detail = errJson["detail"] as? String {
                 throw BackendError.requestFailed(detail)
             }
            throw BackendError.requestFailed("Server Error \(httpResponse.statusCode)")
        }
        
        // Handle empty response for void types
        if allowEmptyResponse && data.isEmpty {
            // Create a typed nil (Any?)
            let nilValue: Any? = nil
            
            // Try to cast it to T. This works if T is an Optional type (e.g. String?).
            if let result = nilValue as? T {
                return result
            }
            
            // If T is NOT optional (e.g. String), we can't return nil.
            throw BackendError.decodingError
        }
        
        return try JSONDecoder().decode(T.self, from: data)
    }
}