//
//  SubscriptionService.swift
//  edum_front
//

import Foundation

struct SubscriptionService {
    private let client = APIClient.shared
    
    func getMySubscription() async throws -> Subscription {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        let subscription: Subscription = try await client.get(
            path: "/me/subscription",
            headers: headers
        )
        
        return subscription
    }
    
    func createSubscription(tier: SubscriptionTier, durationMonths: Int) async throws -> Subscription {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        let request = CreateSubscriptionRequest(
            tier: tier.rawValue,
            durationMonths: durationMonths
        )
        
        let subscription: Subscription = try await client.post(
            path: "/subscriptions",
            body: request,
            headers: headers
        )
        
        return subscription
    }
}
