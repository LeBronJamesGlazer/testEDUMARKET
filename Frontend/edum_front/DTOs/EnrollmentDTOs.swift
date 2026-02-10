//
//  EnrollmentDTOs.swift
//  edum_front
//

import Foundation

// MARK: - POST /enrollments

struct CreateEnrollmentRequest: Encodable {
    let courseId: Int
}
