//
//  Subscription.swift
//  edum_front
//

import Foundation

struct Subscription: Codable, Identifiable {
    let id: Int
    let userId: Int
    let tier: String
    let isActive: Bool
    let startsAt: Date
    let expiresAt: Date
    
    var subscriptionTier: SubscriptionTier {
        SubscriptionTier(rawValue: tier) ?? .free
    }
    
    var hasExpired: Bool {
        expiresAt < Date()
    }
    
    var daysUntilExpiry: Int {
        let days = Calendar.current.dateComponents([.day], from: Date(), to: expiresAt).day ?? 0
        return max(0, days)
    }
    
    var isExpiringSoon: Bool {
        daysUntilExpiry <= 7 && daysUntilExpiry > 0
    }
    
    var formattedExpiryDate: String {
        expiresAt.formatted(date: .abbreviated, time: .omitted)
    }
}
