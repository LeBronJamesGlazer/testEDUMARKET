
import SwiftUI

struct ProviderEditCourseView: View {
    let course: Course
    let onSave: () async -> Void
    
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = ProviderCourseDetailViewModel()
    @StateObject private var scheduleViewModel = ScheduleEditorViewModel()
    
    @State private var title: String
    @State private var description: String
    @State private var mode: String = "ONLINE"
    @State private var isActive: Bool = true
    
    // Schedule management state
    @State private var showingAddSchedule = false
    @State private var editingSchedule: CourseSchedule?
    @State private var scheduleToDelete: CourseSchedule?
    @State private var showingDeleteAlert = false
    
    init(course: Course, onSave: @escaping () async -> Void) {
        self.course = course
        self.onSave = onSave
        _title = State(initialValue: course.title)
        _description = State(initialValue: course.description ?? "")
        _mode = State(initialValue: course.mode)
        _isActive = State(initialValue: course.isActive)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    TextField("Title", text: $title)
                    TextField("Description", text: $description, axis: .vertical)
                }
                
                Section("Settings") {
                    Picker("Mode", selection: $mode) {
                        Text("Online").tag("ONLINE")
                        Text("Offline").tag("OFFLINE")
                        Text("Hybrid").tag("HYBRID")
                    }
                    
                    Toggle("Active", isOn: $isActive)
                }
                
                // MARK: - Schedule Section
                Section {
                    if scheduleViewModel.schedules.isEmpty {
                        Text("No schedule set")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(1...7, id: \.self) { day in
                            if let slotsForDay = scheduleViewModel.schedulesGroupedByDay[day], !slotsForDay.isEmpty {
                                DisclosureGroup {
                                    ForEach(slotsForDay) { schedule in
                                        HStack {
                                            Text(schedule.formattedTimeRange)
                                            Spacer()
                                            Button {
                                                editingSchedule = schedule
                                            } label: {
                                                Image(systemName: "pencil")
                                                    .foregroundColor(.blue)
                                            }
                                            .buttonStyle(.borderless)
                                            
                                            Button {
                                                scheduleToDelete = schedule
                                                showingDeleteAlert = true
                                            } label: {
                                                Image(systemName: "trash")
                                                    .foregroundColor(.red)
                                            }
                                            .buttonStyle(.borderless)
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Text(ScheduleEditorViewModel.dayName(for: day))
                                            .fontWeight(.medium)
                                        Spacer()
                                        Text("\(slotsForDay.count) slot(s)")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }
                    }
                    
                    Button {
                        showingAddSchedule = true
                    } label: {
                        Label("Add Time Slot", systemImage: "plus.circle.fill")
                    }
                } header: {
                    Text("Weekly Schedule")
                } footer: {
                    Text("Define when this course is available each week.")
                }
                
                // Error display
                if let error = scheduleViewModel.errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("Edit Course")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            await viewModel.updateCourse(
                                id: course.id,
                                title: title,
                                description: description,
                                mode: mode,
                                isActive: isActive
                            )
                            await onSave()
                            dismiss()
                        }
                    }
                    .disabled(title.isEmpty || viewModel.loadingState.isLoading)
                }
            }
            .task {
                await scheduleViewModel.loadSchedules(courseId: course.id)
            }
            .sheet(isPresented: $showingAddSchedule) {
                ScheduleEditorSheet(courseId: course.id) {
                    await scheduleViewModel.loadSchedules(courseId: course.id)
                }
            }
            .sheet(item: $editingSchedule) { schedule in
                ScheduleEditorSheet(courseId: course.id, schedule: schedule) {
                    await scheduleViewModel.loadSchedules(courseId: course.id)
                }
            }
            .alert("Delete Time Slot", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    if let schedule = scheduleToDelete {
                        Task {
                            await scheduleViewModel.deleteSchedule(courseId: course.id, scheduleId: schedule.id)
                        }
                    }
                }
            } message: {
                if let schedule = scheduleToDelete {
                    Text("Delete \(schedule.dayName) \(schedule.formattedTimeRange)?")
                }
            }
        }
    }
}
