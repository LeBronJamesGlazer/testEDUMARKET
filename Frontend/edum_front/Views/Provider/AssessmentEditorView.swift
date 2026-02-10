//
//  AssessmentEditorView.swift
//  edum_front
//
//  Manage Assessment (Quiz) and Questions
//

import SwiftUI

struct AssessmentEditorView: View {
    let courseId: Int
    let lessonId: Int?
    let assessment: Assessment?
    let onSave: () async -> Void
    
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = AssessmentEditorViewModel()
    
    @State private var title = ""
    @State private var type = "QUIZ"
    @State private var maxScore = 100
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Quiz Details") {
                    TextField("Title", text: $title)
                    Picker("Type", selection: $type) {
                        Text("Quiz").tag("QUIZ")
                        Text("Test").tag("TEST")
                        Text("Exam").tag("EXAM")
                        Text("Practice").tag("PRACTICE")
                    }
                    Stepper("Max Score: \(maxScore)", value: $maxScore)
                }
            }
            .navigationTitle(assessment == nil ? "New Quiz" : "Edit Quiz")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(assessment == nil ? "Create" : "Save") {
                        Task {
                            let success = await viewModel.saveAssessment(
                                courseId: courseId,
                                lessonId: lessonId,
                                currentAssessment: viewModel.assessment,
                                title: title,
                                type: type,
                                maxScore: maxScore
                            )
                            if success {
                                await onSave()
                                dismiss()
                            }
                        }
                    }
                    .disabled(title.isEmpty || viewModel.loadingState.isLoading)
                }
            }
            .onAppear {
                if let a = assessment {
                    viewModel.assessment = a
                    title = a.title
                    maxScore = a.maxScore
                } else {
                    title = ""
                }
            }
        }
    }
}
