//
//  ScheduleEditorViewModel.swift
//  edum_front
//
//  ViewModel for managing course schedules
//

import Foundation
import SwiftUI
import Combine

@MainActor
class ScheduleEditorViewModel: ObservableObject {
    @Published var schedules: [CourseSchedule] = []
    @Published var loadingState: LoadingState = .idle
    @Published var errorMessage: String?
    
    private let service = ScheduleService()
    
    // MARK: - Computed Properties
    
    /// Schedules grouped by day of week (1-7)
    var schedulesGroupedByDay: [Int: [CourseSchedule]] {
        Dictionary(grouping: schedules) { $0.dayOfWeek }
    }
    
    /// Days that have schedules, sorted
    var daysWithSchedules: [Int] {
        Array(schedulesGroupedByDay.keys).sorted()
    }
    
    // MARK: - Load
    
    func loadSchedules(courseId: Int) async {
        loadingState = .loading
        errorMessage = nil
        
        do {
            schedules = try await service.getSchedules(courseId: courseId)
            loadingState = .success
        } catch {
            errorMessage = error.localizedDescription
            loadingState = .error(errorMessage ?? "Failed to load schedules")
        }
    }
    
    // MARK: - Create
    
    func createSchedule(
        courseId: Int,
        dayOfWeek: Int,
        timeFrom: String,
        timeTo: String
    ) async -> Bool {
        loadingState = .loading
        errorMessage = nil
        
        do {
            _ = try await service.createSchedule(
                courseId: courseId,
                dayOfWeek: dayOfWeek,
                timeFrom: timeFrom,
                timeTo: timeTo
            )
            // Reload after mutation
            await loadSchedules(courseId: courseId)
            return true
        } catch {
            handleError(error)
            return false
        }
    }
    
    // MARK: - Update
    
    func updateSchedule(
        courseId: Int,
        scheduleId: Int,
        dayOfWeek: Int,
        timeFrom: String,
        timeTo: String
    ) async -> Bool {
        loadingState = .loading
        errorMessage = nil
        
        do {
            _ = try await service.updateSchedule(
                courseId: courseId,
                scheduleId: scheduleId,
                dayOfWeek: dayOfWeek,
                timeFrom: timeFrom,
                timeTo: timeTo
            )
            // Reload after mutation
            await loadSchedules(courseId: courseId)
            return true
        } catch {
            handleError(error)
            return false
        }
    }
    
    // MARK: - Delete
    
    func deleteSchedule(courseId: Int, scheduleId: Int) async -> Bool {
        loadingState = .loading
        errorMessage = nil
        
        do {
            try await service.deleteSchedule(courseId: courseId, scheduleId: scheduleId)
            // Reload after mutation
            await loadSchedules(courseId: courseId)
            return true
        } catch {
            handleError(error)
            return false
        }
    }
    
    // MARK: - Helpers
    
    private func handleError(_ error: Error) {
        if let networkError = error as? NetworkError {
            switch networkError {
            case .unauthorized:
                errorMessage = "Please login again."
            case .forbidden:
                errorMessage = "You don't have permission to modify this schedule."
            case .serverError(_, let msg):
                errorMessage = msg ?? "Server error. Please try again."
            default:
                errorMessage = error.localizedDescription
            }
        } else {
            errorMessage = error.localizedDescription
        }
        loadingState = .error(errorMessage ?? "Unknown error")
    }
    
    static func dayName(for dayOfWeek: Int) -> String {
        switch dayOfWeek {
        case 1: return "Monday"
        case 2: return "Tuesday"
        case 3: return "Wednesday"
        case 4: return "Thursday"
        case 5: return "Friday"
        case 6: return "Saturday"
        case 7: return "Sunday"
        default: return "Unknown"
        }
    }
}
