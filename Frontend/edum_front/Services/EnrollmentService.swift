//
//  EnrollmentService.swift
//  edum_front
//

import Foundation

struct EnrollmentService {
    private let client = APIClient.shared
    
    func enroll(courseId: Int) async throws -> EnrollmentResponse {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        let request = CreateEnrollmentRequest(courseId: courseId)
        
        let response: EnrollmentResponse = try await client.post(
            path: "/enrollments",
            body: request,
            headers: headers
        )
        
        Logger.logUserAction(.enrollInCourse(title: "Course #\(courseId)"))
        
        return response
    }
    
    func getMyEnrollments() async throws -> [Enrollment] {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        let enrollments: [Enrollment] = try await client.get(
            path: "/me/enrollments",
            headers: headers
        )
        
        return enrollments
    }
    
    func cancelEnrollment(enrollmentId: Int) async throws {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        try await client.delete(
            path: "/enrollments/\(enrollmentId)",
            headers: headers
        )
        
        Logger.logUserAction(.dropCourse(title: "Enrollment #\(enrollmentId)"))
    }
}
