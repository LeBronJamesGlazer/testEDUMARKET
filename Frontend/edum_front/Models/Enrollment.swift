//
//  Enrollment.swift
//  edum_front
//

import Foundation

struct Enrollment: Codable, Identifiable {
    let id: Int
    let course: CourseSummary
    let status: String
    let enrolledAt: Date
    
    var enrollmentStatus: EnrollmentStatus {
        EnrollmentStatus(rawValue: status) ?? .active
    }
    
    var isActive: Bool { enrollmentStatus == .active }
    
    var formattedEnrollDate: String {
        enrolledAt.formatted(date: .abbreviated, time: .omitted)
    }
}

struct EnrollmentResponse: Codable, Identifiable {
    let id: Int
    let userId: Int
    let courseId: Int
    let status: String
    let enrolledAt: Date
    
    var enrollmentStatus: EnrollmentStatus {
        EnrollmentStatus(rawValue: status) ?? .active
    }
}
