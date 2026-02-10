//
//  ProviderCourseDetailView.swift
//  edum_front
//
//  Course Management: Lessons List
//

import SwiftUI

struct ProviderCourseDetailView: View {
    let courseId: Int
    @StateObject private var viewModel = ProviderCourseDetailViewModel()
    @State private var showingAddLesson = false
    @State private var showingAIGenerateLesson = false
    @State private var showingAIGenerateExam = false
    @State private var showingEditCourse = false
    @State private var showingDeleteAlert = false
    @State private var lessonToDelete: Lesson?
    
    var body: some View {
        List {
            if let course = viewModel.course {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(course.title)
                            .font(.title2)
                            .bold()
                        Text(course.description ?? "")
                            .font(.body)
                            .foregroundColor(.secondary)
                        
                        HStack {
                            if course.isActive {
                                Text("Active")
                                    .font(.caption)
                                    .padding(4)
                                    .background(Color.green.opacity(0.2))
                                    .foregroundColor(.green)
                                    .cornerRadius(4)
                            } else {
                                Text("Inactive")
                                    .font(.caption)
                                    .padding(4)
                                    .background(Color.gray.opacity(0.2))
                                    .foregroundColor(.gray)
                                    .cornerRadius(4)
                            }
                            Text(course.mode)
                                .font(.caption)
                                .padding(4)
                                .background(Color.blue.opacity(0.2))
                                .foregroundColor(.blue)
                                .cornerRadius(4)
                        }
                    }
                }
            }
            
            Section("Lessons") {
                ForEach(viewModel.lessons) { lesson in
                    NavigationLink {
                        LessonDetailView(
                            courseId: courseId,
                            lesson: lesson,
                            onUpdate: {
                                await viewModel.loadData(courseId: courseId)
                            }
                        )
                    } label: {
                        HStack {
                            Text("\(lesson.position). \(lesson.title)")
                            if !lesson.active {
                                Text("Draft")
                                    .font(.caption2)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.orange.opacity(0.2))
                                    .foregroundColor(.orange)
                                    .cornerRadius(4)
                            }
                            Spacer()
                            if lesson.isAiGenerated {
                                Image(systemName: "sparkles")
                                    .foregroundColor(.purple)
                            }
                            if lesson.assessment != nil {
                                Image(systemName: "checkmark.seal.fill")
                                    .foregroundColor(.green)
                            }
                        }
                    }
                }
                .onDelete { indexSet in
                    if let index = indexSet.first {
                        lessonToDelete = viewModel.lessons[index]
                        showingDeleteAlert = true
                    }
                }
                
                Button {
                    showingAddLesson = true
                } label: {
                    Label("Add Lesson", systemImage: "plus")
                }
                
                Button {
                    showingAIGenerateLesson = true
                } label: {
                    Label("Generate Lesson with AI", systemImage: "sparkles")
                        .foregroundColor(.purple)
                }
                
                Button {
                    showingAIGenerateExam = true
                } label: {
                    Label("Generate Exam with AI", systemImage: "sparkles.rectangle.stack")
                        .foregroundColor(.orange)
                }
            }
            
            // Course Exams Section — only shown when exams exist
            if !viewModel.courseExams.isEmpty {
                Section("Course Exams") {
                    ForEach(viewModel.courseExams) { exam in
                        NavigationLink {
                            AssessmentDetailView(
                                courseId: courseId,
                                lessonId: nil,
                                assessment: exam,
                                onUpdate: {
                                    await viewModel.loadData(courseId: courseId)
                                }
                            )
                        } label: {
                            HStack {
                                Image(systemName: "graduationcap.fill")
                                    .foregroundColor(.purple)
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(exam.title)
                                        .font(.headline)
                                    
                                    HStack(spacing: 6) {
                                        Text(exam.assessmentType.displayName)
                                            .font(.caption2)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.purple.opacity(0.2))
                                            .foregroundColor(.purple)
                                            .cornerRadius(4)
                                        
                                        Text("\(exam.maxScore) pts")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                
                                Spacer()
                                
                                if exam.generatedByAi ?? false {
                                    Image(systemName: "sparkles")
                                        .foregroundColor(.purple)
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Manage Course")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") {
                    showingEditCourse = true
                }
            }
        }
        .sheet(isPresented: $showingAddLesson) {
            LessonEditorView(
                courseId: courseId,
                lesson: nil, // Creating new
                onSave: {
                    await viewModel.loadData(courseId: courseId)
                }
            )
        }
        .task {
            await viewModel.loadData(courseId: courseId)
        }
        .sheet(isPresented: $showingAIGenerateLesson) {
            AIGenerateLessonView(courseId: courseId) {
                await viewModel.loadData(courseId: courseId)
            }
        }
        .sheet(isPresented: $showingAIGenerateExam) {
            AIGenerateExamView(courseId: courseId) {
                await viewModel.loadData(courseId: courseId)
            }
        }
        .sheet(isPresented: $showingEditCourse) {
            if let course = viewModel.course {
                ProviderEditCourseView(course: course) {
                    await viewModel.loadData(courseId: courseId)
                }
            }
        }
        .alert("Delete Lesson", isPresented: $showingDeleteAlert, presenting: lessonToDelete) { lesson in
            Button("Delete", role: .destructive) {
                Task {
                    await viewModel.deleteLesson(id: lesson.id)
                    await viewModel.loadData(courseId: courseId)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: { lesson in
            Text("Are you sure you want to delete '\(lesson.title)'?")
        }
    }
}

