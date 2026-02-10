//
//  ProviderCoursesView.swift
//  edum_front
//
//  List of provider courses with management
//

import SwiftUI

struct ProviderCoursesView: View {
    let providerId: Int
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = ProviderCoursesViewModel()
    @State private var showingCreateSheet = false
    @State private var showingDeleteAlert = false
    @State private var courseToDelete: CourseListItem?
    
    var body: some View {
        NavigationStack {
            Group {
                if viewModel.loadingState.isLoading && viewModel.courses.isEmpty {
                    ProgressView()
                } else if viewModel.courses.isEmpty {
                    ContentUnavailableView(
                        "No Courses Yet",
                        systemImage: "book.closed",
                        description: Text("Create your first course to start teaching.")
                    )
                } else {
                    List {
                        ForEach(viewModel.courses) { course in
                            NavigationLink {
                                ProviderCourseDetailView(courseId: course.id)
                            } label: {
                                VStack(alignment: .leading) {
                                    Text(course.title)
                                        .font(.headline)
                                    if course.isActive {
                                        Text("Active")
                                            .font(.caption)
                                            .foregroundColor(.green)
                                    } else {
                                        Text("Draft")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }
                        .onDelete { indexSet in
                            if let index = indexSet.first {
                                courseToDelete = viewModel.courses[index]
                                showingDeleteAlert = true
                            }
                        }
                        
                        Button {
                            showingCreateSheet = true
                        } label: {
                            Label("Create Course", systemImage: "plus")
                        }
                    }
                }
            }
            .navigationTitle("My Courses")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingCreateSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingCreateSheet) {
                ProviderCreateCourseView(providerId: providerId) {
                    await viewModel.fetchCourses(providerId: providerId)
                }
            }
            .alert("Delete Course", isPresented: $showingDeleteAlert, presenting: courseToDelete) { course in
                Button("Delete", role: .destructive) {
                    Task {
                        await viewModel.deleteCourse(id: course.id)
                        await viewModel.fetchCourses(providerId: providerId)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: { course in
                Text("Are you sure you want to delete '\(course.title)'?")
            }
            .refreshable {
                await viewModel.fetchCourses(providerId: providerId)
            }
            .task {
                await viewModel.fetchCourses(providerId: providerId)
            }
        }
    }
}

struct ProviderCreateCourseView: View {
    let providerId: Int
    let onCourseCreated: () async -> Void
    
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = ProviderCoursesViewModel()
    
    @State private var title = ""
    @State private var description = ""
    @State private var subjectId: Int?
    @State private var mode = "ONLINE"
    @State private var isActive = true
    @State private var subjects: [Subject] = []
    @State private var isLoadingSubjects = true
    
    private let subjectService = SubjectService()
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    TextField("Course Title", text: $title)
                    TextField("Description", text: $description, axis: .vertical)
                }
                
                Section("Settings") {
                    if isLoadingSubjects {
                        HStack {
                            Text("Subject")
                            Spacer()
                            ProgressView()
                        }
                    } else if subjects.isEmpty {
                        HStack {
                            Text("Subject")
                            Spacer()
                            Text("No subjects available")
                                .foregroundColor(.red)
                        }
                    } else {
                        Picker("Subject", selection: $subjectId) {
                            Text("Select a subject").tag(nil as Int?)
                            ForEach(subjects) { subject in
                                Text(subject.name).tag(subject.id as Int?)
                            }
                        }
                    }
                    
                    Picker("Mode", selection: $mode) {
                        Text("Online").tag("ONLINE")
                        Text("Offline").tag("OFFLINE")
                        Text("Hybrid").tag("HYBRID")
                    }
                    
                    Toggle("Active", isOn: $isActive)
                }
            }
            .navigationTitle("New Course")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        Task {
                            guard let sid = subjectId else { return }
                            await viewModel.createCourse(
                                providerId: providerId,
                                title: title,
                                description: description,
                                subjectId: sid,
                                mode: mode,
                                isActive: isActive
                            )
                            await onCourseCreated()
                            dismiss()
                        }
                    }
                    .disabled(title.isEmpty || subjectId == nil || viewModel.loadingState.isLoading)
                }
            }
            .task {
                do {
                    subjects = try await subjectService.getSubjects()
                    if subjectId == nil, let first = subjects.first {
                        subjectId = first.id
                    }
                } catch {
                    // Subjects failed to load
                }
                isLoadingSubjects = false
            }
        }
    }
}

