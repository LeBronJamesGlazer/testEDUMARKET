//
//  ProviderService.swift
//  edum_front
//

import Foundation

struct ProviderService {
    private let client = APIClient.shared
    
    func listProviders(
        type: ProviderType? = nil,
        city: String? = nil,
        subjectId: Int? = nil
    ) async throws -> [ProviderListItem] {
        var queryItems: [URLQueryItem] = []
        
        if let type = type {
            queryItems.append(URLQueryItem(name: "type", value: type.rawValue))
        }
        if let city = city {
            queryItems.append(URLQueryItem(name: "city", value: city))
        }
        if let subjectId = subjectId {
            queryItems.append(URLQueryItem(name: "subject_id", value: String(subjectId)))
        }
        
        let providers: [ProviderListItem] = try await client.get(
            path: "/providers",
            queryItems: queryItems.isEmpty ? nil : queryItems
        )
        
        return providers
    }
    
    func getProvider(id: Int) async throws -> Provider {
        let provider: Provider = try await client.get(
            path: "/providers/\(id)"
        )
        return provider
    }
    
    func getProviderCourses(providerId: Int) async throws -> [CourseListItem] {
        let courses: [CourseListItem] = try await client.get(
            path: "/providers/\(providerId)/courses"
        )
        return courses
    }
    
    func getProviderReviews(providerId: Int) async throws -> [Review] {
        let reviews: [Review] = try await client.get(
            path: "/providers/\(providerId)/reviews"
        )
        return reviews
    }
    func getMeProvider() async throws -> Provider {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        let provider: Provider = try await client.get(
            path: "/me/provider",
            headers: headers
        )
        return provider
    }
    
    func createProvider(
        name: String,
        type: ProviderType,
        city: String,
        bioShort: String?,
        latitude: Double,
        longitude: Double
    ) async throws -> Provider {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        
        struct CreateProviderRequest: Encodable {
            let name: String
            let type: String
            let city: String
            let bioShort: String?
            let latitude: Double
            let longitude: Double
        }
        
        let request = CreateProviderRequest(
            name: name,
            type: type.rawValue,
            city: city,
            bioShort: bioShort,
            latitude: latitude,
            longitude: longitude
        )
        
        let provider: Provider = try await client.post(
            path: "/me/provider",
            body: request,
            headers: headers
        )
        return provider
    }
    
    func updateProvider(
        id: Int,
        name: String?,
        city: String?,
        bioShort: String?,
        latitude: Double?,
        longitude: Double?
    ) async throws -> Provider {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        
        struct UpdateProviderRequest: Encodable {
            let name: String?
            let city: String?
            let bioShort: String?
            let latitude: Double?
            let longitude: Double?
        }
        
        let request = UpdateProviderRequest(
            name: name,
            city: city,
            bioShort: bioShort,
            latitude: latitude,
            longitude: longitude
        )
        
        let provider: Provider = try await client.put(
            path: "/providers/\(id)",
            body: request,
            headers: headers
        )
        return provider
    }
    
    func getMyCourses() async throws -> [CourseListItem] {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        let courses: [CourseListItem] = try await client.get(
            path: "/me/courses",
            headers: headers
        )
        return courses
    }
    
    func createCourse(
        providerId: Int,
        title: String,
        description: String,
        subjectId: Int,
        mode: String = "ONLINE",
        isActive: Bool = true
    ) async throws -> Course {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        
        struct CreateCourseRequest: Encodable {
            let providerId: Int
            let subjectId: Int
            let title: String
            let description: String
            let mode: String
            let isActive: Bool
        }
        
        let request = CreateCourseRequest(
            providerId: providerId,
            subjectId: subjectId,
            title: title,
            description: description,
            mode: mode,
            isActive: isActive
        )
        
        let course: Course = try await client.post(
            path: "/providers/\(providerId)/courses",
            body: request,
            headers: headers
        )
        return course
    }
    
    func updateCourse(
        id: Int,
        title: String?,
        description: String?,
        mode: String?,
        isActive: Bool?
    ) async throws -> Course {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        
        struct UpdateCourseRequest: Encodable {
            let title: String?
            let description: String?
            let mode: String?
            let isActive: Bool?
        }
        
        let request = UpdateCourseRequest(
            title: title,
            description: description,
            mode: mode,
            isActive: isActive
        )
        
        let course: Course = try await client.put(
            path: "/courses/\(id)",
            body: request,
            headers: headers
        )
        return course
    }
    
    func deleteCourse(id: Int) async throws {
        guard let headers = TokenManager.shared.authHeaders() else {
             throw NetworkError.unauthorized
        }
        try await client.delete(
            path: "/courses/\(id)",
            headers: headers
        )
    }
}
