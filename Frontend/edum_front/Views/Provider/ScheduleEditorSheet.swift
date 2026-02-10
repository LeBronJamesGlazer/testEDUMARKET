//
//  ScheduleEditorSheet.swift
//  edum_front
//
//  Sheet for adding/editing a schedule time slot
//

import SwiftUI

struct ScheduleEditorSheet: View {
    let courseId: Int
    let schedule: CourseSchedule? // nil = creating new, non-nil = editing
    let onSave: () async -> Void
    
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = ScheduleEditorViewModel()
    
    @State private var selectedDay: Int
    @State private var timeFrom: Date
    @State private var timeTo: Date
    @State private var isSaving = false
    
    private let days = [
        (1, "Monday"),
        (2, "Tuesday"),
        (3, "Wednesday"),
        (4, "Thursday"),
        (5, "Friday"),
        (6, "Saturday"),
        (7, "Sunday")
    ]
    
    init(
        courseId: Int,
        schedule: CourseSchedule? = nil,
        onSave: @escaping () async -> Void
    ) {
        self.courseId = courseId
        self.schedule = schedule
        self.onSave = onSave
        
        // Initialize state from existing schedule or defaults
        if let schedule = schedule {
            _selectedDay = State(initialValue: schedule.dayOfWeek)
            _timeFrom = State(initialValue: Self.parseTime(schedule.timeFrom) ?? Self.defaultTime(hour: 9))
            _timeTo = State(initialValue: Self.parseTime(schedule.timeTo) ?? Self.defaultTime(hour: 10))
        } else {
            _selectedDay = State(initialValue: 1) // Monday
            _timeFrom = State(initialValue: Self.defaultTime(hour: 9))
            _timeTo = State(initialValue: Self.defaultTime(hour: 10))
        }
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Day") {
                    Picker("Day of Week", selection: $selectedDay) {
                        ForEach(days, id: \.0) { day in
                            Text(day.1).tag(day.0)
                        }
                    }
                    .pickerStyle(.menu)
                }
                
                Section("Time") {
                    DatePicker(
                        "Start Time",
                        selection: $timeFrom,
                        displayedComponents: .hourAndMinute
                    )
                    
                    DatePicker(
                        "End Time",
                        selection: $timeTo,
                        displayedComponents: .hourAndMinute
                    )
                }
                
                if let error = viewModel.errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle(schedule == nil ? "Add Time Slot" : "Edit Time Slot")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            await save()
                        }
                    }
                    .disabled(isSaving || !isValid)
                }
            }
        }
    }
    
    private var isValid: Bool {
        timeFrom < timeTo
    }
    
    private func save() async {
        isSaving = true
        
        let timeFromStr = formatTimeForAPI(timeFrom)
        let timeToStr = formatTimeForAPI(timeTo)
        
        let success: Bool
        if let existingSchedule = schedule {
            // Update
            success = await viewModel.updateSchedule(
                courseId: courseId,
                scheduleId: existingSchedule.id,
                dayOfWeek: selectedDay,
                timeFrom: timeFromStr,
                timeTo: timeToStr
            )
        } else {
            // Create
            success = await viewModel.createSchedule(
                courseId: courseId,
                dayOfWeek: selectedDay,
                timeFrom: timeFromStr,
                timeTo: timeToStr
            )
        }
        
        isSaving = false
        
        if success {
            await onSave()
            dismiss()
        }
    }
    
    // MARK: - Time Helpers
    
    /// Formats Date to HH:MM for API (will be converted to HH:MM:SS in service)
    private func formatTimeForAPI(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
    
    /// Parse HH:MM string to Date
    private static func parseTime(_ timeStr: String) -> Date? {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.date(from: timeStr)
    }
    
    /// Create a default date with given hour
    private static func defaultTime(hour: Int) -> Date {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        components.hour = hour
        components.minute = 0
        return Calendar.current.date(from: components) ?? Date()
    }
}
