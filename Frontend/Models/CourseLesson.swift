//
//  CourseLesson.swift
//  edum_front
//
//  Course lesson model matching backend schema
//

import Foundation

// MARK: - Course Lesson
/// CourseLesson model matching backend `course_lessons` table
///
/// | Field       | Type    | Optional | Description                         |
/// |-------------|---------|----------|-------------------------------------|
/// | id          | Int     | No       | Primary key                         |
/// | courseId    | Int     | No       | Reference to courses.id             |
/// | title       | String  | No       | Lesson title                        |
/// | contentUrl  | String  | Yes      | URL to video/file                   |
/// | contentType | String  | No       | VIDEO, ARTICLE, or FILE             |
/// | position    | Int     | Yes      | Order in course                     |
/// | isActive    | Bool    | Yes      | Whether lesson is active            |
/// | createdAt   | Date    | Yes      | Creation timestamp                  |
struct CourseLesson: Codable, Identifiable {
    let id: Int
    let courseId: Int
    let title: String
    let contentUrl: String?
    let contentType: String
    let position: Int?
    let isActive: Bool?
    let createdAt: Date?
    
    // NOTE: No explicit CodingKeys - decoder uses .convertFromSnakeCase
    
    // MARK: - Computed Properties
    
    var lessonContentType: LessonContentType {
        LessonContentType(rawValue: contentType.uppercased()) ?? .article
    }
    
    var contentIcon: String {
        switch lessonContentType {
        case .video: return "play.circle"
        case .article: return "doc.text"
        case .file: return "doc"
        }
    }
}

// MARK: - Lesson Content Type
/// Matches backend CHECK constraint: content_type IN ('VIDEO','ARTICLE','FILE')
enum LessonContentType: String, Codable, CaseIterable {
    case video = "VIDEO"
    case article = "ARTICLE"
    case file = "FILE"
    
    var displayName: String {
        rawValue.capitalized
    }
}

// MARK: - Course Lesson Request DTOs

/// Request body for creating a lesson
struct CreateLessonRequest: Encodable {
    let courseId: Int
    let title: String
    let contentUrl: String?
    let contentType: String
    let position: Int?
}

/// Request body for updating a lesson
struct UpdateLessonRequest: Encodable {
    let title: String?
    let contentUrl: String?
    let contentType: String?
    let position: Int?
    let isActive: Bool?
}
