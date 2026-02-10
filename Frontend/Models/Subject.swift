//
//  Subject.swift
//  edum_front
//

import Foundation

struct Subject: Codable, Identifiable {
    let id: Int
    let name: String
    let category: String?
}

struct SubjectSummary: Codable, Identifiable {
    let id: Int
    let name: String
    let category: String?
}
