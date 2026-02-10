//
//  AIGenerateLessonView.swift
//  edum_front
//
//  Sheet to generate lesson using AI
//

import SwiftUI

struct AIGenerateLessonView: View {
    let courseId: Int
    let onGenerate: () async -> Void
    
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = AIGenerateLessonViewModel()
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Topic") {
                    TextField("Enter topic (e.g. Calculus Basics)", text: $viewModel.topic)
                }
                
                Section("Lesson Type") {
                    Picker("Type", selection: $viewModel.contentType) {
                        Text("Article").tag(ContentType.article)
                        Text("Video").tag(ContentType.video)
                    }
                    .pickerStyle(.segmented)
                }
                
                Section("Quiz Settings") {
                    Toggle("Include Quiz", isOn: $viewModel.includeQuiz)
                    
                    if viewModel.includeQuiz {
                        Stepper("Questions: \(viewModel.questionsCount)", value: $viewModel.questionsCount, in: 3...15)
                        
                        Picker("Quiz Type", selection: $viewModel.quizType) {
                            Text("Quiz").tag(AssessmentType.quiz)
                            Text("Test").tag(AssessmentType.test)
                            Text("Exam").tag(AssessmentType.exam)
                        }
                    }
                }
                
                if let error = viewModel.errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Generate Lesson")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task {
                            let success = await viewModel.generate(courseId: courseId)
                            if success {
                                await onGenerate()
                                dismiss()
                            }
                        }
                    } label: {
                        if viewModel.loadingState.isLoading {
                            ProgressView()
                        } else {
                            Text("Generate")
                        }
                    }
                    .disabled(viewModel.topic.isEmpty || viewModel.loadingState.isLoading)
                }
            }

            .interactiveDismissDisabled(viewModel.loadingState.isLoading)
            .disabled(viewModel.loadingState.isLoading)
            .overlay {
                if viewModel.loadingState.isLoading {
                    ZStack {
                        Color.black.opacity(0.4)
                            .edgesIgnoringSafeArea(.all)
                        
                        VStack(spacing: 16) {
                            ProgressView()
                                .scaleEffect(1.5)
                                .tint(.white)
                            
                            Text("Generating lesson with AI...\nThis may take up to a minute.")
                                .font(.headline)
                                .multilineTextAlignment(.center)
                                .foregroundColor(.white)
                        }
                        .padding(24)
                        .background(Color(.systemGray6).opacity(0.9))
                        .cornerRadius(12)
                        .shadow(radius: 10)
                    }
                }
            }
        }
    }
}
