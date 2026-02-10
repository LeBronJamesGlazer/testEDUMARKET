//
//  ScheduleService.swift
//  edum_front
//
//  Service for course schedule CRUD operations
//

import Foundation

struct ScheduleService {
    private let client = APIClient.shared
    
    // MARK: - Request DTOs
    
    /// Request body for POST /courses/{course_id}/schedules
    struct CreateScheduleRequest: Encodable {
        let courseId: Int
        let dayOfWeek: Int
        let timeFrom: String  // HH:MM:SS format
        let timeTo: String    // HH:MM:SS format
        
        enum CodingKeys: String, CodingKey {
            case courseId = "course_id"
            case dayOfWeek = "day_of_week"
            case timeFrom = "time_from"
            case timeTo = "time_to"
        }
    }
    
    /// Request body for PUT /courses/{course_id}/schedules/{schedule_id}
    struct UpdateScheduleRequest: Encodable {
        let dayOfWeek: Int?
        let timeFrom: String?  // HH:MM:SS format
        let timeTo: String?    // HH:MM:SS format
        
        enum CodingKeys: String, CodingKey {
            case dayOfWeek = "day_of_week"
            case timeFrom = "time_from"
            case timeTo = "time_to"
        }
    }
    
    // MARK: - Get Schedules (Public)
    
    /// GET /api/v1/courses/{course_id}/schedules
    func getSchedules(courseId: Int) async throws -> [CourseSchedule] {
        let schedules: [CourseSchedule] = try await client.get(
            path: "/courses/\(courseId)/schedules"
        )
        return schedules
    }
    
    // MARK: - Create Schedule (Auth Required)
    
    /// POST /api/v1/courses/{course_id}/schedules
    /// Time format must be HH:MM:SS
    func createSchedule(
        courseId: Int,
        dayOfWeek: Int,
        timeFrom: String,
        timeTo: String
    ) async throws -> CourseSchedule {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        // Ensure time format HH:MM:SS
        let formattedTimeFrom = formatTimeForAPI(timeFrom)
        let formattedTimeTo = formatTimeForAPI(timeTo)
        
        let request = CreateScheduleRequest(
            courseId: courseId,
            dayOfWeek: dayOfWeek,
            timeFrom: formattedTimeFrom,
            timeTo: formattedTimeTo
        )
        
        let schedule: CourseSchedule = try await client.post(
            path: "/courses/\(courseId)/schedules",
            body: request,
            headers: headers
        )
        
        return schedule
    }
    
    // MARK: - Update Schedule (Auth Required)
    
    /// PUT /api/v1/courses/{course_id}/schedules/{schedule_id}
    func updateSchedule(
        courseId: Int,
        scheduleId: Int,
        dayOfWeek: Int? = nil,
        timeFrom: String? = nil,
        timeTo: String? = nil
    ) async throws -> CourseSchedule {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        let request = UpdateScheduleRequest(
            dayOfWeek: dayOfWeek,
            timeFrom: timeFrom.map { formatTimeForAPI($0) },
            timeTo: timeTo.map { formatTimeForAPI($0) }
        )
        
        let schedule: CourseSchedule = try await client.put(
            path: "/courses/\(courseId)/schedules/\(scheduleId)",
            body: request,
            headers: headers
        )
        
        return schedule
    }
    
    // MARK: - Delete Schedule (Auth Required)
    
    /// DELETE /api/v1/courses/{course_id}/schedules/{schedule_id}
    func deleteSchedule(courseId: Int, scheduleId: Int) async throws {
        guard let headers = TokenManager.shared.authHeaders() else {
            throw NetworkError.unauthorized
        }
        
        try await client.delete(
            path: "/courses/\(courseId)/schedules/\(scheduleId)",
            headers: headers
        )
    }
    
    // MARK: - Helpers
    
    /// Ensures time is in HH:MM:SS format for API
    private func formatTimeForAPI(_ time: String) -> String {
        // If already HH:MM:SS, return as-is
        if time.count == 8 && time.contains(":") {
            return time
        }
        // If HH:MM, append :00
        if time.count == 5 && time.contains(":") {
            return "\(time):00"
        }
        // Fallback
        return time
    }
}
