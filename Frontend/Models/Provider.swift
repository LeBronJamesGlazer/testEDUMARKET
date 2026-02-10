//
//  Provider.swift
//  edum_front
//

import Foundation

struct Provider: Codable, Identifiable {
    let id: Int
    let name: String
    let type: String
    let city: String?
    let latitude: Double?
    let longitude: Double?
    let bioShort: String?
    let rating: Double?
    let reviewsCount: Int?
    
    var providerType: ProviderType {
        ProviderType(rawValue: type) ?? .tutor
    }
    
    var isSchool: Bool { providerType == .school }
    var isTutor: Bool { providerType == .tutor }
    
    var hasLocation: Bool {
        latitude != nil && longitude != nil
    }
}

struct ProviderListItem: Codable, Identifiable {
    let id: Int
    let name: String
    let type: String
    let city: String?
    let rating: Double?
    let reviewsCount: Int?
    
    var providerType: ProviderType {
        ProviderType(rawValue: type) ?? .tutor
    }
    
    var hasReviews: Bool {
        (reviewsCount ?? 0) > 0
    }
}

struct ProviderSummary: Codable, Identifiable {
    let id: Int
    let name: String
    let type: String
    
    var providerType: ProviderType {
        ProviderType(rawValue: type) ?? .tutor
    }
}
