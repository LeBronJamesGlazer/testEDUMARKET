import SwiftUI
import Combine

struct OptionEditorView: View {
    let questionId: Int
    let option: ProviderOption?
    let onSave: () async -> Void
    
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = OptionEditorViewModel()
    
    @State private var text: String
    @State private var isCorrect: Bool
    
    init(questionId: Int, option: ProviderOption?, onSave: @escaping () async -> Void) {
        self.questionId = questionId
        self.option = option
        self.onSave = onSave
        // Initialize state directly from option — avoids .onAppear timing issues
        _text = State(initialValue: option?.answerText ?? "")
        _isCorrect = State(initialValue: option?.isCorrect ?? false)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                TextField("Answer Text", text: $text)
                Toggle("Correct Answer", isOn: $isCorrect)
                
                if let error = viewModel.errorMessage {
                    Text(error).foregroundColor(.red)
                }
            }
            .navigationTitle(option == nil ? "New Option" : "Edit Option")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            let savedText = text
                            let savedCorrect = isCorrect
                            await viewModel.saveOption(
                                questionId: questionId,
                                optionId: option?.id,
                                text: savedText,
                                isCorrect: savedCorrect
                            )
                            await onSave()
                            dismiss()
                        }
                    }
                    .disabled(text.isEmpty || viewModel.loadingState.isLoading)
                }
            }
        }
    }
}

@MainActor
class OptionEditorViewModel: ObservableObject {
    @Published var loadingState: LoadingState = .idle
    @Published var errorMessage: String?
    
    private let service = AssessmentService()
    
    func saveOption(questionId: Int, optionId: Int?, text: String, isCorrect: Bool) async {
        loadingState = .loading
        errorMessage = nil
        do {
            if isCorrect {
                // Fetch question via GET to find currently correct option and unset it
                let question = try await service.getQuestion(id: questionId)
                if let existingCorrect = question.answerOptions.first(where: { $0.isCorrect }) {
                    if existingCorrect.id != optionId {
                        _ = try await service.updateOption(id: existingCorrect.id, text: nil, isCorrect: false)
                    }
                }
            }
            
            if let id = optionId {
                _ = try await service.updateOption(id: id, text: text, isCorrect: isCorrect)
            } else {
                _ = try await service.createOption(questionId: questionId, text: text, isCorrect: isCorrect)
            }
            loadingState = .success
        } catch {
            errorMessage = error.localizedDescription
            loadingState = .error(error.localizedDescription)
        }
    }
}
