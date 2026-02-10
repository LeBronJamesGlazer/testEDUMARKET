//
//  User.swift
//  edum_front
//

import Foundation

struct User: Codable, Identifiable {
    let id: Int
    let email: String
    let fullName: String
    let role: String
    let birthDate: String?
    let grade: String?
    
    var userRole: UserRole {
        UserRole(rawValue: role) ?? .student
    }
    
    var isStudent: Bool { userRole == .student }
    var isProvider: Bool { userRole == .provider }
    var isAdmin: Bool { userRole == .admin }
    var canCreateCourse: Bool { isProvider || isAdmin }
    var canCreateProvider: Bool { isProvider || isAdmin }
}

struct UserSummary: Codable, Identifiable {
    let id: Int
    let fullName: String
}
