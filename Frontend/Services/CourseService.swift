//
//  CourseService.swift
//  edum_front
//

import Foundation

struct CourseService {
    private let client = APIClient.shared
    
    func getCourse(id: Int) async throws -> Course {
        let course: Course = try await client.get(
            path: "/courses/\(id)"
        )
        return course
    }
    
    func getCourseSchedules(courseId: Int) async throws -> [CourseSchedule] {
        let schedules: [CourseSchedule] = try await client.get(
            path: "/courses/\(courseId)/schedules"
        )
        return schedules
    }
    
    func getCourseLessons(courseId: Int) async throws -> [Lesson] {
        // Include auth headers so backend returns ALL lessons for providers
        // Without auth, backend filters to is_active=true only (student view)
        let headers = TokenManager.shared.authHeaders()
        let lessons: [Lesson] = try await client.get(
            path: "/courses/\(courseId)/lessons",
            headers: headers
        )
        return lessons
    }
    
    func getCourseAssessments(courseId: Int) async throws -> [Assessment] {
        let assessments: [Assessment] = try await client.get(
            path: "/courses/\(courseId)/assessments"
        )
        return assessments
    }
    
    func getCourseReviews(courseId: Int) async throws -> [Review] {
        let reviews: [Review] = try await client.get(
            path: "/courses/\(courseId)/reviews"
        )
        return reviews
    }
}
