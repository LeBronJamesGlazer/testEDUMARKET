//
//  AssessmentQuizView.swift
//  edum_front
//
//  Quiz UI for taking assessments
//

import SwiftUI
import Combine

struct AssessmentQuizView: View {
    let assessmentId: Int
    let assessmentTitle: String
    
    @StateObject private var viewModel = AssessmentQuizViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Group {
                switch viewModel.state {
                case .loading:
                    ProgressView("Loading questions...")
                    
                case .questions:
                    questionsView
                    
                case .submitting:
                    VStack(spacing: 16) {
                        ProgressView()
                        Text("Submitting answers...")
                            .foregroundColor(.secondary)
                    }
                    
                case .results:
                    resultsView
                    
                case .error(let message):
                    errorView(message: message)
                }
            }
            .navigationTitle(assessmentTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(viewModel.state == .results ? "Close" : "Cancel") { dismiss() }
                }
            }
            .task {
                await viewModel.loadAssessmentData(assessmentId: assessmentId)
            }
        }
    }
    
    // MARK: - Questions View
    private var questionsView: some View {
        Group {
            if viewModel.questions.isEmpty {
                // Empty state
                VStack(spacing: 16) {
                    Image(systemName: "doc.questionmark")
                        .font(.system(size: 60))
                        .foregroundColor(.secondary)
                    
                    Text("This assessment has no questions yet")
                        .font(.headline)
                    
                    Text("Please check back later or contact your instructor.")
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            } else {
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            ForEach(viewModel.sortedQuestions) { question in
                                QuestionCard(
                                    question: question,
                                    selectedOptionId: viewModel.selectedAnswers[question.id],
                                    onSelectOption: { optionId in
                                        viewModel.selectAnswer(questionId: question.id, optionId: optionId)
                                    },
                                    showResult: false
                                )
                            }
                        }
                        .padding()
                    }
                    
                    // Submit button
                    VStack(spacing: 8) {
                        Divider()
                        
                        HStack {
                            Text("\(viewModel.answeredCount)/\(viewModel.totalQuestions) answered")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Spacer()
                        }
                        .padding(.horizontal)
                        
                        Button {
                            Task {
                                await viewModel.submitAnswers(assessmentId: assessmentId)
                            }
                        } label: {
                            Text("Submit Test")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(viewModel.canSubmit ? Color.blue : Color.gray)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                        }
                        .disabled(!viewModel.canSubmit)
                        .padding(.horizontal)
                        .padding(.bottom)
                    }
                    .background(Color(.systemBackground))
                }
            }
        }
    }
    
    // MARK: - Results View
    private var resultsView: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 24) {
                    // Result Header
                    if let result = viewModel.finalResult {
                        VStack(spacing: 12) {
                            Image(systemName: result.passed ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .font(.system(size: 60))
                                .foregroundColor(result.passed ? .green : .red)
                            
                            Text(result.passed ? "Passed" : "Failed")
                                .font(.title)
                                .fontWeight(.bold)
                                .foregroundColor(result.passed ? .green : .red)
                            
                            Text("Score: \(result.score) / \(viewModel.totalQuestions)")
                                .font(.title3)
                                .fontWeight(.semibold)
                            
                            Text("Submitted: \(viewModel.formatDate(result.createdAt))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(result.passed ? Color.green.opacity(0.1) : Color.red.opacity(0.1))
                        .cornerRadius(16)
                    }
                    
                    // Question Breakdown
                    VStack(alignment: .leading, spacing: 24) {
                        Text("Breakdown")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        ForEach(viewModel.sortedQuestions) { question in
                            QuestionCard(
                                question: question,
                                selectedOptionId: viewModel.getSelectedAnswerForResult(questionId: question.id),
                                onSelectOption: { _ in },
                                showResult: true,
                                result: viewModel.getResultForQuestion(questionId: question.id)
                            )
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
        }
    }
    
    // MARK: - Error View
    private func errorView(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 60))
                .foregroundColor(.red)
            
            Text("Error")
                .font(.title2)
                .fontWeight(.bold)
            
            Text(message)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Button("Try Again") {
                Task {
                    await viewModel.loadAssessmentData(assessmentId: assessmentId)
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}

// MARK: - Question Card (Shared for Quiz & Result)
struct QuestionCard: View {
    let question: AssessmentQuestion
    let selectedOptionId: Int?
    let onSelectOption: (Int) -> Void
    let showResult: Bool
    var result: AssessmentQuestionResult? = nil
    
    // Does the user get the question correct overall?
    private var isUserCorrect: Bool {
        result?.isCorrect ?? false
    }
    
    // Explicitly derive correct option ID from result
    private var correctOptionId: Int? {
        result?.correctOptionId
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(alignment: .top, spacing: 8) {
                if showResult {
                    Image(systemName: isUserCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundColor(isUserCorrect ? .green : .red)
                        .font(.title3)
                }
                
                Text("\(question.orderIndex).")
                    .font(.headline)
                    .foregroundColor(.blue)
                
                Text(question.questionText)
                    .font(.body)
            }
            
            // Options: Render ONE single list of ALL options
            VStack(spacing: 8) {
                ForEach(question.answerOptions) { option in
                    ResultOptionRow(
                        option: option,
                        isSelected: selectedOptionId == option.id,
                        isUserCorrect: isUserCorrect,
                        isCorrectAnswer: correctOptionId == option.id,
                        showResult: showResult,
                        onSelect: { onSelectOption(option.id) }
                    )
                }
            }
        }
        .padding()
        .background(showResult ? (isUserCorrect ? Color.green.opacity(0.05) : Color.red.opacity(0.05)) : Color(.systemGray6))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(showResult ? (isUserCorrect ? Color.green.opacity(0.3) : Color.red.opacity(0.3)) : Color.clear, lineWidth: 1)
        )
    }
}

// MARK: - Option Row
struct ResultOptionRow: View {
    let option: AssessmentAnswerOption
    let isSelected: Bool
    let isUserCorrect: Bool
    let isCorrectAnswer: Bool
    let showResult: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                // Icon Logic
                if showResult {
                    if isSelected {
                        // User selected this
                        if isUserCorrect {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                        } else {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.red)
                        }
                    } else if isCorrectAnswer {
                        // Not selected, but is the correct answer
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    } else {
                        // Neutral (Unselected, incorrect option)
                        Image(systemName: "circle")
                            .foregroundColor(.secondary)
                    }
                } else {
                    // Quiz Mode
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(isSelected ? .blue : .secondary)
                }
                
                // Text
                Text(option.answerText)
                    .foregroundColor(textColor)
                    .fontWeight(fontWeight)
                    .multilineTextAlignment(.leading)
                
                Spacer()
                
                // Labels Logic
                if showResult {
                    if isSelected {
                        if isUserCorrect {
                            Text("Correct")
                                .font(.caption)
                                .foregroundColor(.green)
                        } else {
                            Text("Your Answer")
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    } else if isCorrectAnswer {
                        Text("Correct Answer")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                }
            }
            .padding()
            .background(backgroundColor)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(borderColor, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(showResult)
    }
    
    // UI Helpers
    
    private var textColor: Color {
        if !showResult { return .primary }
        
        if isSelected {
            return isUserCorrect ? .green : .red // Green if correct selection, Red if wrong selection
        }
        if isCorrectAnswer {
            return .green // Always green for correct answer
        }
        return .primary
    }
    
    private var fontWeight: Font.Weight {
        if !showResult { return isSelected ? .medium : .regular }
        
        if isSelected || isCorrectAnswer {
            return .medium
        }
        return .regular
    }
    
    private var backgroundColor: Color {
        if !showResult {
            return isSelected ? Color.blue.opacity(0.1) : Color(.systemBackground)
        }
        
        if isSelected {
            return isUserCorrect ? Color.green.opacity(0.1) : Color.red.opacity(0.1)
        }
        if isCorrectAnswer {
            return Color.green.opacity(0.1)
        }
        return Color.clear
    }
    
    private var borderColor: Color {
        if !showResult {
            return isSelected ? Color.blue : Color.gray.opacity(0.3)
        }
        // Result mode borders
        if isSelected {
             return isUserCorrect ? .green : .red
        }
        if isCorrectAnswer {
            return .green
        }
        return Color.clear
    }
}

// MARK: - ViewModel
@MainActor
class AssessmentQuizViewModel: ObservableObject {
    enum ViewState: Equatable {
        case loading
        case questions
        case submitting
        case results
        case error(String)
    }
    
    @Published var state: ViewState = .loading
    @Published var questions: [AssessmentQuestion] = []
    @Published var selectedAnswers: [Int: Int] = [:] // [questionId: optionId]
    @Published var finalResult: AssessmentFinalResult?
    
    private let assessmentService = AssessmentService()
    
    var sortedQuestions: [AssessmentQuestion] {
        questions.sorted { $0.orderIndex < $1.orderIndex }
    }
    
    var totalQuestions: Int {
        questions.count
    }
    
    var answeredCount: Int {
        selectedAnswers.count
    }
    
    var canSubmit: Bool {
        !questions.isEmpty && answeredCount == totalQuestions
    }
    
    func selectAnswer(questionId: Int, optionId: Int) {
        selectedAnswers[questionId] = optionId
    }
    
    func formatDate(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }
    
    func getSelectedAnswerForResult(questionId: Int) -> Int? {
        // Find selected answer from the result if possible, or fallback to local state
        if let result = finalResult?.results.first(where: { $0.questionId == questionId }) {
            return result.selectedOptionId
        }
        return selectedAnswers[questionId]
    }
    
    func getResultForQuestion(questionId: Int) -> AssessmentQuestionResult? {
        return finalResult?.results.first(where: { $0.questionId == questionId })
    }
    
    func loadAssessmentData(assessmentId: Int) async {
        state = .loading
        
        do {
            // 1. Try to fetch existing result first (Read-Only Mode)
            do {
                let result = try await assessmentService.getAssessmentResult(assessmentId: assessmentId)
                
                // Result exists! Load questions to render breakdown text
                let questionsResponse = try await assessmentService.getAssessmentQuestions(assessmentId: assessmentId)
                questions = questionsResponse.questions
                finalResult = result
                state = .results
                return
            } catch let error as NetworkError {
                // If 404, it means assessment is NOT completed. Proceed to load quiz.
                if case .notFound = error {
                    // Continue to loading questions
                } else {
                    throw error // Rethrow 403, 500, etc.
                }
            } catch {
                throw error
            }
            
            // 2. Load questions for taking the quiz (Write Mode)
            let response = try await assessmentService.getAssessmentQuestions(assessmentId: assessmentId)
            questions = response.questions
            selectedAnswers = [:]
            state = .questions
            
        } catch let error as NetworkError {
            switch error {
            case .notFound:
                state = .error("Assessment not found")
            case .forbidden:
                state = .error("You are not enrolled in this course")
            case .unauthorized:
                state = .error("Please log in to take this assessment")
            default:
                state = .error("Failed to load assessment. Please try again.")
            }
        } catch {
            state = .error("An unexpected error occurred")
        }
    }
    
    func submitAnswers(assessmentId: Int) async {
        guard canSubmit else { return }
        
        state = .submitting
        
        let answerItems = selectedAnswers.map { questionId, optionId in
            SubmitAnswerItem(questionId: questionId, answerOptionId: optionId)
        }
        
        do {
            let result = try await assessmentService.submitAnswers(
                assessmentId: assessmentId,
                answers: answerItems
            )
            finalResult = result
            state = .results
        } catch let error as NetworkError {
            switch error {
            case .conflict:
                // Race condition: Assessment completed elsewhere.
                // Reload full data to show the result.
                await loadAssessmentData(assessmentId: assessmentId)
                
            case .notFound:
                state = .error("Assessment not found")
            case .forbidden:
                 state = .error("You are not enrolled in this course")
            case .serverError(let statusCode, let message):
                if statusCode == 400 {
                    state = .error(message ?? "Invalid submission. Please check your answers.")
                } else {
                    state = .error("Server error. Please try again.")
                }
            default:
                state = .error("Failed to submit answers. Please try again.")
            }
        } catch {
            state = .error("An unexpected error occurred")
        }
    }
}
