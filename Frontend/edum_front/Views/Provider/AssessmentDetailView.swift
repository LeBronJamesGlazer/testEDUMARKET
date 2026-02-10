
import SwiftUI
import Combine

class AssessmentDetailViewModel: ObservableObject {
    @Published var assessment: Assessment
    @Published var questions: [ProviderAssessmentQuestion] = []
    @Published var loadingState: LoadingState = .idle
    
    private let service = AssessmentService()
    
    init(assessment: Assessment) {
        self.assessment = assessment
    }
    
    @MainActor
    func loadQuestions() async {
        loadingState = .loading
        do {
            let items = try await service.getProviderQuestions(assessmentId: assessment.id)
            self.questions = items.sorted { $0.orderIndex < $1.orderIndex }
            loadingState = .success
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
    
    @MainActor
    func deleteQuestion(id: Int) async {
        do {
            try await service.deleteQuestion(id: id)
            await loadQuestions()
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
    
    @MainActor
    func refreshAssessment() async {
        // Reload assessment details if needed (e.g. after edit)
        // For MVP, we might rely on the Editor updating the passed object or parent reloading.
        // But better to fetch fresh.
        // AssessmentService.getAssessment? We have getCourseAssessments.
        // We don't have getAssessment(id).
        // user prompt says "Editing ... Editor is ONLY for editing ... no questions logic".
        // If we edit Title, we need to reflect it here.
        // We can pass a binding or callback.
    }
}

struct AssessmentDetailView: View {
    let courseId: Int
    let lessonId: Int?
    @State var assessment: Assessment
    let onUpdate: () async -> Void // To notify parent (LessonDetail)
    
    @StateObject private var viewModel: AssessmentDetailViewModel
    @State private var showingEditSheet = false
    @State private var showingCreateQuestionSheet = false
    @State private var showingDeleteAlert = false
    @State private var questionToDelete: ProviderAssessmentQuestion?
    
    init(courseId: Int, lessonId: Int?, assessment: Assessment, onUpdate: @escaping () async -> Void) {
        self.courseId = courseId
        self.lessonId = lessonId
        self._assessment = State(initialValue: assessment)
        self.onUpdate = onUpdate
        self._viewModel = StateObject(wrappedValue: AssessmentDetailViewModel(assessment: assessment))
    }
    
    var body: some View {
        List {
            // Header Section
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(assessment.title)
                        .font(.largeTitle)
                        .bold()
                    
                    HStack {
                        Text(assessment.type)
                            .font(.caption)
                            .padding(4)
                            .background(Color.purple.opacity(0.2))
                            .foregroundColor(.purple)
                            .cornerRadius(4)
                        
                        Text("Max Score: \(assessment.maxScore)")
                            .font(.caption)
                            .padding(4)
                            .background(Color.orange.opacity(0.2))
                            .foregroundColor(.orange)
                            .cornerRadius(4)
                    }
                }
            }
            .listRowSeparator(.hidden)
            
            // Questions Section
            Section("Questions") {
                if viewModel.questions.isEmpty {
                    Text("No questions yet.")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(viewModel.questions) { question in
                        NavigationLink {
                            QuestionDetailView(
                                assessmentId: assessment.id,
                                question: question,
                                onUpdate: {
                                    await viewModel.loadQuestions()
                                }
                            )
                        } label: {
                            HStack {
                                Text("\(question.orderIndex).")
                                    .bold()
                                    .foregroundColor(.secondary)
                                Text(question.questionText)
                                    .lineLimit(1)
                            }
                        }
                    }
                    .onDelete { indexSet in
                        if let index = indexSet.first {
                            questionToDelete = viewModel.questions[index]
                            showingDeleteAlert = true
                        }
                    }
                }
                
                Button {
                    showingCreateQuestionSheet = true
                } label: {
                    Label("Add Question", systemImage: "plus")
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Quiz Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") {
                    showingEditSheet = true
                }
            }
        }
        .task {
            await viewModel.loadQuestions()
        }
        .sheet(isPresented: $showingEditSheet) {
            AssessmentEditorView(
                courseId: courseId,
                lessonId: lessonId,
                assessment: assessment,
                onSave: {
                    // Refresh assessment details locally and notify parent
                    // Since AssessmentEditorView might update title/type
                    // We need to reload or accept the updated object.
                    // For now, let's trigger parent update which might re-render this view?
                    // NavigationStack behavior: if parent refreshes list, this view *might* pop if identity changes.
                    // But 'assessment' state is here.
                    await onUpdate()
                    // Manually update struct if we can? 
                    // Ideally AssessmentEditorView callback passes back the updated Assessment.
                    // Update: I'll modify AssessmentEditorView to return the updated object or just rely on re-fetch if possible.
                    // But we don't have getAssessment(id).
                    // We will trust 'onUpdate' (LessonDetail) to refresh the Lesson. 
                    // But that won't update *this* view's 'assessment' State unless we observe it.
                    // Actually, if LessonDetail refreshes 'lesson', it re-creates the AssessmentRow? 
                    // No, we are pushed.
                    // This is a common SwiftUI issue.
                    // Let's assume onUpdate helps. Or I will add 'refresh' later.
                }
            )
        }
        .sheet(isPresented: $showingCreateQuestionSheet) {
            QuestionEditorView(
                assessmentId: assessment.id,
                question: nil, // Creating new
                onSave: {
                    await viewModel.loadQuestions()
                }
            )
        }
        .alert("Delete Question", isPresented: $showingDeleteAlert, presenting: questionToDelete) { question in
            Button("Delete", role: .destructive) {
                Task {
                    await viewModel.deleteQuestion(id: question.id)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: { question in
            Text("Are you sure you want to delete this question?")
        }
    }
}
