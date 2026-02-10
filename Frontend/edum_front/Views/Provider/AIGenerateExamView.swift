//
//  AIGenerateExamView.swift
//  edum_front
//
//  Sheet to generate a course-level exam using AI.
//  Uses generateLesson with includeQuiz=true, quizType=exam.
//

import SwiftUI

struct AIGenerateExamView: View {
    let courseId: Int
    let onGenerate: () async -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var topic: String = ""
    @State private var questionsCount: Int = 10
    @State private var loadingState: LoadingState = .idle
    @State private var errorMessage: String?
    
    private let aiService = AIService()
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Exam Topic") {
                    TextField("e.g. Final Exam — All Topics", text: $topic)
                }
                
                Section("Settings") {
                    Stepper("Questions: \(questionsCount)", value: $questionsCount, in: 5...30)
                }
                
                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Generate Exam")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task {
                            await generate()
                        }
                    } label: {
                        if loadingState.isLoading {
                            ProgressView()
                        } else {
                            Text("Generate")
                        }
                    }
                    .disabled(topic.isEmpty || loadingState.isLoading)
                }
            }
            .interactiveDismissDisabled(loadingState.isLoading)
            .disabled(loadingState.isLoading)
            .overlay {
                if loadingState.isLoading {
                    ZStack {
                        Color.black.opacity(0.4)
                            .edgesIgnoringSafeArea(.all)
                        
                        VStack(spacing: 16) {
                            ProgressView()
                                .scaleEffect(1.5)
                                .tint(.white)
                            
                            Text("Generating exam with AI...\nThis may take up to a minute.")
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
    
    private func generate() async {
        loadingState = .loading
        errorMessage = nil
        
        do {
            try await aiService.generateLesson(
                courseId: courseId,
                topic: topic,
                contentType: "ARTICLE",
                includeQuiz: true,
                questionsCount: questionsCount,
                quizType: AssessmentType.exam.rawValue
            )
            loadingState = .success
            await onGenerate()
            dismiss()
        } catch {
            if let networkError = error as? NetworkError {
                switch networkError {
                case .unauthorized:
                    errorMessage = "Please login again."
                case .forbidden:
                    errorMessage = "You don't have permission to do this."
                case .conflict(let msg):
                    errorMessage = msg ?? "Conflict error."
                case .serverError(_, let msg):
                    errorMessage = msg ?? "AI generation failed, please try again."
                default:
                    errorMessage = error.localizedDescription
                }
            } else {
                errorMessage = error.localizedDescription
            }
            loadingState = .error(errorMessage ?? "Unknown error")
        }
    }
}
