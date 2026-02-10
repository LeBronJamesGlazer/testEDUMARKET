//
//  AIGenerateQuizView.swift
//  edum_front
//
//  Sheet to generate quiz using AI
//

import SwiftUI

struct AIGenerateQuizView: View {
    let lessonId: Int
    let onGenerate: () async -> Void
    
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = AIGenerateQuizViewModel()
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Quiz Settings") {
                    Picker("Type", selection: $viewModel.type) {
                        Text("Quiz").tag(AssessmentType.quiz)
                        Text("Test").tag(AssessmentType.test)
                        Text("Exam").tag(AssessmentType.exam)
                    }
                    
                    Stepper("Questions: \(viewModel.questionsCount)", value: $viewModel.questionsCount, in: 3...15)
                }
                
                if let error = viewModel.errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("Generate Quiz")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task {
                            let success = await viewModel.generate(lessonId: lessonId)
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
                    .disabled(viewModel.loadingState.isLoading)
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
                            
                            Text("Generating quiz with AI...\nThis may take up to a minute.")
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
