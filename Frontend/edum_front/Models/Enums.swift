//
//  Enums.swift
//  edum_front
//

import Foundation

enum UserRole: String, Codable, CaseIterable {
    case student = "STUDENT"
    case provider = "PROVIDER"
    case admin = "ADMIN"
    
    var displayName: String {
        rawValue.capitalized
    }
}

enum ProviderType: String, Codable, CaseIterable {
    case school = "SCHOOL"
    case tutor = "TUTOR"
    
    var displayName: String {
        rawValue.capitalized
    }
}

enum CourseMode: String, Codable, CaseIterable {
    case online = "ONLINE"
    case offline = "OFFLINE"
    case hybrid = "HYBRID"
    
    var displayName: String {
        rawValue.capitalized
    }
}

enum EnrollmentStatus: String, Codable {
    case active = "ACTIVE"
    case cancelled = "CANCELLED"
    case completed = "COMPLETED"
}

enum SubscriptionTier: String, Codable, CaseIterable {
    case free = "FREE"
    case premium = "PREMIUM"
    
    var displayName: String {
        rawValue.capitalized
    }
}

enum AssessmentType: String, Codable {
    case quiz = "QUIZ"
    case test = "TEST"
    case assignment = "ASSIGNMENT"
    case exam = "EXAM"
}

enum ContentType: String, Codable {
    case video = "VIDEO"
    case article = "ARTICLE"
    case file = "FILE"
}
