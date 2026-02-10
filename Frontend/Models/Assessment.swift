//
//  Assessment.swift
//  edum_front
//
//  Updated to support Final Exam filtering (lessonId)
//

import Foundation

struct Assessment: Codable, Identifiable {
    let id: Int
    let title: String
    let type: String
    let maxScore: Int
    let lessonId: Int? // nil -> Final Exam, used for filtering
    let generatedByAi: Bool?
    
    var assessmentType: AssessmentType {
        AssessmentType(rawValue: type) ?? .quiz
    }
}

struct AssessmentResult: Codable, Identifiable {
    let id: Int
    let assessmentId: Int
    let userId: Int
    let score: Int
    let passed: Bool
    let createdAt: Date
}
