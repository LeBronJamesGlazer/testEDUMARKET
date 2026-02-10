//
//  Course.swift
//  edum_front
//

import Foundation

struct Course: Codable, Identifiable {
    let id: Int
    let title: String
    let description: String?
    let subject: SubjectSummary?
    let provider: ProviderSummary?
    let mode: String
    let isActive: Bool
    
    var courseMode: CourseMode {
        CourseMode(rawValue: mode) ?? .online
    }
    
    var isOnline: Bool { courseMode == .online }
}

struct CourseListItem: Codable, Identifiable {
    let id: Int
    let title: String
    let subject: SubjectSummary?
    let mode: String
    let isActive: Bool
    
    var courseMode: CourseMode {
        CourseMode(rawValue: mode) ?? .online
    }
}

struct CourseSummary: Codable, Identifiable {
    let id: Int
    let title: String
    let mode: String
    
    var courseMode: CourseMode {
        CourseMode(rawValue: mode) ?? .online
    }
}
