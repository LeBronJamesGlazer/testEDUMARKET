//
//  ReviewDTOs.swift
//  edum_front
//

import Foundation

// MARK: - POST /courses/{course_id}/reviews

struct CreateReviewRequest: Encodable {
    let rating: Int
    let comment: String
}
