//
//  Lesson.swift
//  edum_front
//
//  Updated to match final backend contract
//

import Foundation

struct Lesson: Codable, Identifiable {
    let id: Int
    let title: String
    let contentType: String
    let contentText: String?
    let contentUrl: String?
    let generatedByAi: Bool? // Optional as per contract "MAY include" or just standard JSON decoding
    var isActive: Bool?
    let position: Int
    let assessment: Assessment?
    
    // MARK: - Computed Properties
    
    var lessonContentType: ContentType {
        ContentType(rawValue: contentType.uppercased()) ?? .video
    }
    
    var isAiGenerated: Bool {
        generatedByAi ?? false
    }
    
    var active: Bool {
        isActive ?? false // SAFETY: Default to draft if missing - prevents accidental exposure
    }
}
