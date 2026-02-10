//
//  QuestionEditorView.swift
//  edum_front
//
//  Edit Question and Options
//

import SwiftUI

struct QuestionEditorView: View {
    let assessmentId: Int
    let question: ProviderAssessmentQuestion?
    let onSave: () async -> Void
    
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = QuestionEditorViewModel()
    
    @State private var text = ""
    @State private var explanation = ""

    
    var body: some View {
        NavigationStack {
            Form {
                Section("Question") {
                    TextField("Question Text", text: $text, axis: .vertical)
                        .lineLimit(2...4)
                    TextField("Explanation (Optional)", text: $explanation, axis: .vertical)

                }
            }
            .navigationTitle(question == nil ? "New Question" : "Edit Question")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            let success = await viewModel.saveQuestion(
                                assessmentId: assessmentId,
                                question: viewModel.question ?? question,
                                text: text,
                                explanation: explanation
                            )
                            if success {
                                await onSave()
                                dismiss()
                            }
                        }
                    }
                    .disabled(text.isEmpty || viewModel.loadingState.isLoading)
                }
            }
            .onAppear {
                viewModel.assessmentId = assessmentId
                if let q = question {
                    viewModel.question = q
                    text = q.questionText
                    explanation = q.explanation ?? ""
                } else {
                    viewModel.assessmentId = assessmentId
                }
            }
        }
    }
}
