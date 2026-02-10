
import SwiftUI
import Combine

@MainActor
class QuestionDetailViewModel: ObservableObject {
    @Published var question: ProviderAssessmentQuestion
    @Published var loadingState: LoadingState = .idle
    private let service = AssessmentService()
    let assessmentId: Int
    
    init(question: ProviderAssessmentQuestion, assessmentId: Int) {
        self.question = question
        self.assessmentId = assessmentId
    }
    
    /// Reload using GET /questions/{id} — single source of truth
    func reloadQuestion() async {
        loadingState = .loading
        do {
            self.question = try await service.getQuestion(id: question.id)
            loadingState = .success
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
    
    func deleteOption(id: Int) async {
        do {
            try await service.deleteOption(id: id)
            await reloadQuestion()
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
    
    /// Radio-like toggle: set one option correct, immediately unset all others locally,
    /// then persist to backend, then re-fetch from GET for truth.
    func toggleCorrectOption(optionId: Int) async {
        // 1. Capture original options before UI update (to know what was correct)
        let originalOptions = question.answerOptions
        
        // 2. Immediately update UI (radio behavior)
        var updatedOptions = question.answerOptions
        for i in updatedOptions.indices {
            updatedOptions[i] = ProviderOption(
                id: updatedOptions[i].id,
                answerText: updatedOptions[i].answerText,
                isCorrect: updatedOptions[i].id == optionId
            )
        }
        question = ProviderAssessmentQuestion(
            id: question.id,
            questionText: question.questionText,
            explanation: question.explanation,
            orderIndex: question.orderIndex,
            generatedByAi: question.generatedByAi,
            answerOptions: updatedOptions
        )
        
        // 3. Persist: set new correct, then unset old correct
        do {
            _ = try await service.updateOption(id: optionId, text: nil, isCorrect: true)
            
            // Unset any previously correct options (from original snapshot)
            for opt in originalOptions where opt.id != optionId && opt.isCorrect {
                _ = try await service.updateOption(id: opt.id, text: nil, isCorrect: false)
            }
            
            // 4. Re-fetch from GET for ground truth
            await reloadQuestion()
        } catch {
            loadingState = .error(error.localizedDescription)
            // Re-fetch to restore true state
            await reloadQuestion()
        }
    }
}

struct QuestionDetailView: View {
    let assessmentId: Int
    let onUpdate: () async -> Void
    
    @StateObject private var viewModel: QuestionDetailViewModel
    
    @State private var showingEditSheet = false
    @State private var showingOptionEditor = false
    @State private var showingDeleteAlert = false
    @State private var optionToDelete: ProviderOption?
    @State private var selectedOption: ProviderOption?

    init(assessmentId: Int, question: ProviderAssessmentQuestion, onUpdate: @escaping () async -> Void) {
        self.assessmentId = assessmentId
        self.onUpdate = onUpdate
        self._viewModel = StateObject(wrappedValue: QuestionDetailViewModel(question: question, assessmentId: assessmentId))
    }
    
    var body: some View {
        List {
            // Header
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(viewModel.question.questionText)
                        .font(.title2)
                        .bold()
                    
                    if let explanation = viewModel.question.explanation, !explanation.isEmpty {
                        Text(explanation)
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                    
                    HStack(spacing: 8) {
                        Text("Order: \(viewModel.question.orderIndex)")
                            .font(.caption)
                            .padding(4)
                            .background(Color.blue.opacity(0.1))
                            .foregroundColor(.blue)
                            .cornerRadius(4)
                        
                        if viewModel.question.generatedByAi ?? false {
                            Label("AI Generated", systemImage: "sparkles")
                                .font(.caption)
                                .padding(4)
                                .background(Color.purple.opacity(0.1))
                                .foregroundColor(.purple)
                                .cornerRadius(4)
                        }
                    }
                }
            }
            .listRowSeparator(.hidden)
            
            // Options with radio-like correct toggle
            Section("Answer Options") {
                let options = viewModel.question.answerOptions
                if !options.isEmpty {
                    ForEach(options) { option in
                        HStack {
                            // Tap text area to edit the option
                            Button {
                                selectedOption = option
                                showingOptionEditor = true
                            } label: {
                                Text(option.answerText)
                                    .foregroundColor(.primary)
                            }
                            .buttonStyle(.plain)
                            
                            Spacer()
                            
                            // Radio-like correct toggle
                            Button {
                                Task {
                                    await viewModel.toggleCorrectOption(optionId: option.id)
                                }
                            } label: {
                                Image(systemName: option.isCorrect ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(option.isCorrect ? .green : .gray)
                                    .font(.title3)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 2)
                    }
                    .onDelete { indexSet in
                        if let index = indexSet.first {
                            optionToDelete = viewModel.question.answerOptions[index]
                            showingDeleteAlert = true
                        }
                    }
                } else {
                    Text("No options yet.")
                        .foregroundColor(.secondary)
                }
                
                Button {
                    selectedOption = nil
                    showingOptionEditor = true
                } label: {
                    Label("Add Option", systemImage: "plus")
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Question Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") {
                    showingEditSheet = true
                }
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            QuestionEditorView(
                assessmentId: assessmentId,
                question: viewModel.question,
                onSave: {
                    await viewModel.reloadQuestion()
                    await onUpdate()
                }
            )
        }
        .sheet(isPresented: $showingOptionEditor) {
            OptionEditorView(
                questionId: viewModel.question.id,
                option: selectedOption,
                onSave: {
                    await viewModel.reloadQuestion()
                }
            )
        }
        .alert("Delete Option", isPresented: $showingDeleteAlert, presenting: optionToDelete) { option in
            Button("Delete", role: .destructive) {
                Task {
                    await viewModel.deleteOption(id: option.id)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: { option in
            Text("Are you sure you want to delete this option?")
        }
        .task {
            // Always load from GET endpoint on appear
            await viewModel.reloadQuestion()
        }
    }
}
