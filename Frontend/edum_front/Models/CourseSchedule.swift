//
//  CourseSchedule.swift
//  edum_front
//

import Foundation

struct CourseSchedule: Codable, Identifiable {
    let id: Int
    let dayOfWeek: Int
    let timeFrom: String
    let timeTo: String
    
    var dayName: String {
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
    
    /// Formats time for display (HH:MM)
    var formattedTimeRange: String {
        "\(timeFrom) – \(timeTo)"
    }
}
