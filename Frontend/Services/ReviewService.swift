//
//  ReviewService.swift
//  edum_front
//

import Foundation

struct ReviewService {
    private let client = APIClient.shared
    
    func getCourseReviews(courseId: Int) async throws -> [Review] {
        let reviews: [Review] = try await client.get(
            path: "/courses/\(courseId)/reviews"
        )
        return reviews
    }
    
    func createReview(courseId: Int, rating: Int, comment: String) async throws -> ReviewResponse {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        let request = CreateReviewRequest(rating: rating, comment: comment)
        
        let response: ReviewResponse = try await client.post(
            path: "/courses/\(courseId)/reviews",
            body: request,
            headers: headers
        )
        
        return response
    }
}
