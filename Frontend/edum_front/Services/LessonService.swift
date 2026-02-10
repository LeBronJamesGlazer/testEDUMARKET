//
//  LessonService.swift
//  edum_front
//
//  Service for managing lessons (Provider side)
//

import Foundation

struct LessonService {
    private let client = APIClient.shared
    
    // MARK: - Lesson Management
    
    func createLesson(
        courseId: Int,
        title: String,
        contentType: String,
        contentText: String?,
        contentUrl: String?,
        generatedByAi: Bool,
        position: Int,
        isActive: Bool
    ) async throws -> Lesson {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        
        struct CreateLessonRequest: Encodable {
            let title: String
            let contentType: String
            let contentText: String?
            let contentUrl: String?
            let generatedByAi: Bool
            let position: Int
            let isActive: Bool
        }
        
        let request = CreateLessonRequest(
            title: title,
            contentType: contentType,
            contentText: contentText,
            contentUrl: contentUrl,
            generatedByAi: generatedByAi,
            position: position,
            isActive: isActive
        )
        
        let lesson: Lesson = try await client.post(
            path: "/courses/\(courseId)/lessons",
            body: request,
            headers: headers
        )
        return lesson
    }
    
    func updateLesson(
        courseId: Int,
        lessonId: Int,
        title: String?,
        contentType: String?,
        contentText: String?,
        contentUrl: String?,
        position: Int?,
        isActive: Bool?
    ) async throws -> Lesson {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        
        struct UpdateLessonRequest: Encodable {
            let title: String?
            let contentType: String?
            let contentText: String?
            let contentUrl: String?
            let position: Int?
            let isActive: Bool?
        }
        
        let request = UpdateLessonRequest(
            title: title,
            contentType: contentType,
            contentText: contentText,
            contentUrl: contentUrl,
            position: position,
            isActive: isActive
        )
        
        let lesson: Lesson = try await client.put(
            path: "/courses/\(courseId)/lessons/\(lessonId)",
            body: request,
            headers: headers
        )
        return lesson
    }
    
    func deleteLesson(lessonId: Int) async throws {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        try await client.delete(
            path: "/lessons/\(lessonId)",
            headers: headers
        )
    }
}
