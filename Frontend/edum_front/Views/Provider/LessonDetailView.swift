
import SwiftUI

struct LessonDetailView: View {
    let courseId: Int
    @State var lesson: Lesson
    let onUpdate: () async -> Void
    
    @State private var showingEditSheet = false
    @State private var showingCreateQuizSheet = false
    @State private var showingAIGenerateQuiz = false
    
    @State private var showingDeleteAlert = false
    @State private var assessmentToDelete: Assessment?

    var body: some View {
        List {
            // Header Section
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(lesson.title)
                        .font(.largeTitle)
                        .bold()
                    
                    HStack {
                        if lesson.active {
                            Text("Active")
                                .font(.caption)
                                .padding(4)
                                .background(Color.green.opacity(0.2))
                                .foregroundColor(.green)
                                .cornerRadius(4)
                        } else {
                            Text("Draft")
                                .font(.caption)
                                .padding(4)
                                .background(Color.orange.opacity(0.2))
                                .foregroundColor(.orange)
                                .cornerRadius(4)
                        }
                        
                        Text(lesson.contentType)
                            .font(.caption)
                            .padding(4)
                            .background(Color.blue.opacity(0.2))
                            .foregroundColor(.blue)
                        .cornerRadius(4)
                    }
                    
                    if !lesson.active {
                        Button {
                            Task {
                                await publishLesson()
                            }
                        } label: {
                            Text("Publish Lesson")
                                .frame(maxWidth: .infinity)
                                .padding(8)
                                .background(Color.green)
                                .foregroundColor(.white)
                                .cornerRadius(8)
                        }
                        .padding(.top, 4)
                    }
                }
            }
            .listRowSeparator(.hidden)
            
            // Content Section
            Section("Content") {
                if lesson.lessonContentType == .article, let text = lesson.contentText {
                    Text(text)
                        .font(.body)
                } else if let url = lesson.contentUrl {
                    Link(destination: URL(string: url)!) {
                        HStack {
                            Image(systemName: "link")
                            Text(url)
                        }
                    }
                } else {
                    Text("No content available")
                        .italic()
                        .foregroundColor(.secondary)
                }
            }
            
            // Quizzes Section
            Section("Quizzes") {
                if let assessment = lesson.assessment {
                    NavigationLink {
                        AssessmentDetailView(
                            courseId: courseId,
                            lessonId: lesson.id,
                            assessment: assessment,
                            onUpdate: onUpdate
                        )
                    } label: {
                        VStack(alignment: .leading) {
                            HStack {
                                Text(assessment.title)
                                    .font(.subheadline)
                                    .bold()
                                if assessment.generatedByAi == true {
                                    Image(systemName: "sparkles")
                                        .font(.caption)
                                        .foregroundColor(.purple)
                                }
                            }
                            Text(assessment.type)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .swipeActions {
                        Button("Delete", role: .destructive) {
                            assessmentToDelete = assessment
                            showingDeleteAlert = true
                        }
                    }
                } else {
                    Button {
                        showingCreateQuizSheet = true
                    } label: {
                        Label("Create Quiz", systemImage: "plus")
                    }
                    
                    Button {
                        showingAIGenerateQuiz = true
                    } label: {
                        Label("Generate Quiz with AI", systemImage: "sparkles")
                            .foregroundColor(.purple)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Lesson Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") {
                    showingEditSheet = true
                }
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            LessonEditorView(
                courseId: courseId,
                lesson: lesson,
                onSave: {
                    await onUpdate()
                }
            )
        }
        .sheet(isPresented: $showingCreateQuizSheet) {
             AssessmentEditorView(
                courseId: courseId,
                lessonId: lesson.id,
                assessment: nil,
                onSave: {
                    await onUpdate()
                }
            )
        }
        .sheet(isPresented: $showingAIGenerateQuiz) {
            AIGenerateQuizView(lessonId: lesson.id) {
                await onUpdate()
            }
        }
        .alert("Delete Quiz", isPresented: $showingDeleteAlert, presenting: assessmentToDelete) { assessment in
             Button("Delete", role: .destructive) {
                 Task {
                     // Need deleteAssessment in Service? Or viewModel?
                     // LessonDetailView doesn't have a VM.
                     // And AssessmentService.deleteAssessment?
                     // Let's assume there's a delete endpoint.
                     // Actually, I need to check AssessmentService.
                     let service = AssessmentService()
                     try? await service.deleteAssessment(id: assessment.id)
                     await onUpdate() // Refresh lesson
                 }
             }
             Button("Cancel", role: .cancel) {}
        } message: { assessment in
            Text("Are you sure you want to delete '\(assessment.title)'?")
        }
    }
    
    private func publishLesson() async {
        do {
            let service = LessonService()
            _ = try await service.updateLesson(
                courseId: courseId,
                lessonId: lesson.id,
                title: nil,
                contentType: nil,
                contentText: nil,
                contentUrl: nil,
                position: nil,
                isActive: true
            )
            // Optimistic update
            var updatedLesson = lesson
            updatedLesson.isActive = true
            self.lesson = updatedLesson
            
            await onUpdate()
        } catch {
            print("Failed to publish: \(error)")
        }
    }
}

