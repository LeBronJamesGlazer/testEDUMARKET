//
//  AssessmentDTOs.swift
//  edum_front
//

import Foundation

// MARK: - POST /courses/{course_id}/assessments/{assessment_id}/submit

struct SubmitAssessmentRequest: Encodable {
    let score: Int
}
