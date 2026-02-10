//
//  SubjectService.swift
//  edum_front
//

import Foundation

struct SubjectService {
    private let client = APIClient.shared
    
    func getSubjects() async throws -> [Subject] {
        let subjects: [Subject] = try await client.get(
            path: "/subjects"
        )
        return subjects
    }
}
