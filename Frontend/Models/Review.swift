//
//  Review.swift
//  edum_front
//

import Foundation

struct Review: Codable, Identifiable {
    let id: Int
    let user: UserSummary
    let rating: Int
    let comment: String?
    let createdAt: Date
    
    var formattedDate: String {
        createdAt.formatted(date: .abbreviated, time: .omitted)
    }
}

struct ReviewResponse: Codable, Identifiable {
    let id: Int
    let userId: Int
    let courseId: Int
    let rating: Int
    let comment: String
    let createdAt: Date
}

// Provider review with course info for aggregation
struct ProviderReview: Identifiable {
    let id: Int
    let review: Review
    let courseTitle: String
    
    var rating: Int { review.rating }
    var comment: String? { review.comment }
    var user: UserSummary { review.user }
    var formattedDate: String { review.formattedDate }
}
