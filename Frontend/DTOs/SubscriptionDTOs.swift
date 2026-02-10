//
//  SubscriptionDTOs.swift
//  edum_front
//

import Foundation

// MARK: - POST /subscriptions

struct CreateSubscriptionRequest: Encodable {
    let tier: String
    let durationMonths: Int
}
