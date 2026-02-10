//
//  SchoolTeacher.swift
//  edum_front
//
//  School teacher model matching backend schema
//

import Foundation

// MARK: - School Teacher
/// SchoolTeacher model matching backend `school_teachers` table
///
/// | Field           | Type    | Optional | Description                    |
/// |-----------------|---------|----------|--------------------------------|
/// | id              | Int     | No       | Primary key                    |
/// | providerId      | Int     | No       | Reference to providers.id      |
/// | fullName        | String  | No       | Teacher's name                 |
/// | bio             | String  | Yes      | Teacher biography              |
/// | position        | String  | Yes      | Job position/title             |
/// | experienceYears | Int     | Yes      | Years of experience            |
/// | isActive        | Bool    | Yes      | Whether teacher is active      |
/// | createdAt       | Date    | Yes      | Creation timestamp             |
struct SchoolTeacher: Codable, Identifiable {
    let id: Int
    let providerId: Int
    let fullName: String
    let bio: String?
    let position: String?
    let experienceYears: Int?
    let isActive: Bool?
    let createdAt: Date?
    
    // NOTE: No explicit CodingKeys - decoder uses .convertFromSnakeCase
    
    // MARK: - Computed Properties
    
    var formattedExperience: String? {
        guard let years = experienceYears else { return nil }
        return "\(years) year\(years == 1 ? "" : "s") experience"
    }
}

// MARK: - School Teacher Request DTOs

/// Request body for creating a teacher
struct CreateTeacherRequest: Encodable {
    let providerId: Int
    let fullName: String
    let bio: String?
    let position: String?
    let experienceYears: Int?
}

/// Request body for updating a teacher
struct UpdateTeacherRequest: Encodable {
    let fullName: String?
    let bio: String?
    let position: String?
    let experienceYears: Int?
    let isActive: Bool?
}
