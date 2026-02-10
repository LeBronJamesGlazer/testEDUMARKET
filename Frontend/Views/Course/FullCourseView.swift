//
//  FullCourseView.swift
//  edum_front
//
//  Full course access for enrolled users - shows lessons, schedule, assessments
//

import SwiftUI
import Combine

// MARK: - Full Course View
struct FullCourseView: View {
    let courseId: Int
    
    @StateObject private var viewModel = FullCourseViewModel()
    @State private var selectedTab: CourseContentTab = .lessons
    
    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.course == nil {
                ProgressView("Loading course...")
            } else if let course = viewModel.course {
                VStack(spacing: 0) {
                    // Course header
                    CourseContentHeader(course: course)
                    
                    // Tab picker
                    Picker("Content", selection: $selectedTab) {
                        ForEach(CourseContentTab.allCases) { tab in
                            Text(tab.title).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding()
                    
                    // Content based on selected tab
                    TabView(selection: $selectedTab) {
                        // REFACTORED: Lessons Tab now handles the primary course flow
                        LessonsTabView(
                            lessons: viewModel.lessons,
                            finalExams: viewModel.finalExams,
                            isLoading: viewModel.lessonsLoading
                        )
                        .tag(CourseContentTab.lessons)
                        
                        ScheduleTabView(schedules: viewModel.schedules, isLoading: viewModel.schedulesLoading)
                            .tag(CourseContentTab.schedule)
                        
                        CourseInfoTabView(course: course)
                            .tag(CourseContentTab.info)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                }
            } else if viewModel.error != nil {
                ErrorView(
                    message: "Failed to load course",
                    retryAction: { Task { await viewModel.loadAll(courseId: courseId) } }
                )
            } else {
                Text("Course not found")
                    .foregroundColor(.secondary)
            }
        }
        .navigationTitle("Course Content")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.loadAll(courseId: courseId)
        }
    }
}

// MARK: - Course Content Tab
enum CourseContentTab: String, CaseIterable, Identifiable {
    case lessons, schedule, info // Removed 'assessments' tab as they are now integrated or separate
    
    var id: String { rawValue }
    
    var title: String {
        switch self {
        case .lessons: return "Lessons"
        case .schedule: return "Schedule"
        case .info: return "Info"
        }
    }
}

// MARK: - Course Content Header
struct CourseContentHeader: View {
    let course: Course
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(course.title)
                    .font(.title2)
                    .fontWeight(.bold)
                    .lineLimit(2)
                
                Spacer()
                
                Text(course.courseMode.displayName)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(course.isOnline ? Color.blue : Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(4)
            }
            
            if let subject = course.subject {
                HStack {
                    Image(systemName: "book.fill")
                        .foregroundColor(.blue)
                        .font(.caption)
                    Text(subject.name)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            
            if let provider = course.provider {
                HStack {
                    Image(systemName: provider.providerType == .school ? "building.2.fill" : "person.fill")
                        .foregroundColor(.secondary)
                        .font(.caption)
                    Text(provider.name)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
    }
}

// MARK: - Lessons Tab View (Main Learning Flow)
struct LessonsTabView: View {
    let lessons: [Lesson]
    let finalExams: [Assessment]
    let isLoading: Bool
    
    var body: some View {
        Group {
            if isLoading {
                ProgressView()
            } else if lessons.isEmpty && finalExams.isEmpty {
                EmptyContentView(
                    icon: "play.rectangle",
                    title: "No Content",
                    message: "Course content will appear here when available."
                )
            } else {
                ScrollView {
                    VStack(spacing: 24) {
                        // 1. Lessons List
                        if !lessons.isEmpty {
                            VStack(alignment: .leading, spacing: 16) {
                                ForEach(lessons) { lesson in
                                    LessonExpandableRow(lesson: lesson)
                                }
                            }
                            .padding(.horizontal)
                        }
                        
                        // 2. Final Exams Section
                        if !finalExams.isEmpty {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Exams")
                                    .font(.title3)
                                    .fontWeight(.bold)
                                    .padding(.horizontal)
                                
                                ForEach(finalExams) { exam in
                                    FinalExamRow(exam: exam)
                                        .padding(.horizontal)
                                }
                            }
                            .padding(.top, 10)
                        }
                    }
                    .padding(.vertical)
                }
            }
        }
    }
}

// MARK: - Expandable Lesson Row
struct LessonExpandableRow: View {
    let lesson: Lesson
    @State private var isExpanded = false
    @State private var showQuiz = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header (Always Visible)
            Button {
                withAnimation(.spring()) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 12) {
                    // Position Indicator
                    ZStack {
                        Circle()
                            .fill(lesson.active ? Color.blue : Color.gray)
                            .frame(width: 32, height: 32)
                        
                        Text("\(lesson.position)")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(lesson.title)
                            .font(.headline)
                            .foregroundColor(.primary)
                            .multilineTextAlignment(.leading)
                           
                        // AI Badge & Type
                        HStack(spacing: 8) {
                            if lesson.isAiGenerated {
                                Text("AI Generated")
                                    .font(.caption2)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.purple.opacity(0.1))
                                    .foregroundColor(.purple)
                                    .cornerRadius(4)
                            }
                            
                            HStack(spacing: 4) {
                                Image(systemName: lesson.lessonContentType.icon)
                                    .font(.caption)
                                Text(lesson.lessonContentType.displayName)
                                    .font(.caption)
                            }
                            .foregroundColor(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color(.systemBackground))
            }
            .buttonStyle(.plain)
            
            // Expanded Content
            if isExpanded {
                VStack(alignment: .leading, spacing: 16) {
                    Divider()
                    
                    // 1. Primary Content
                    renderContent()
                    
                    // 2. Quiz Button (if exists)
                    if let assessment = lesson.assessment {
                        Divider()
                        
                        Button {
                            showQuiz = true
                        } label: {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Take Quiz")
                                Spacer()
                                Image(systemName: "arrow.right")
                            }
                            .font(.headline)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                        }
                        .padding(.top, 4)
                        .sheet(isPresented: $showQuiz) {
                            AssessmentQuizView(
                                assessmentId: assessment.id,
                                assessmentTitle: assessment.title
                            )
                        }
                    }
                }
                .padding()
                .background(Color(.secondarySystemBackground).opacity(0.3))
            }
        }
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
    
    // Content Rendering Helper
    @ViewBuilder
    private func renderContent() -> some View {
        switch lesson.lessonContentType {
        case .video:
            VStack(alignment: .leading, spacing: 12) {
                if let urlString = lesson.contentUrl, let url = URL(string: urlString) {
                    // Placeholder for Video Player
                    // In a real app, use AVPlayer or a WebView
                    Link(destination: url) {
                        ZStack {
                            Rectangle()
                                .fill(Color.black)
                                .aspectRatio(16/9, contentMode: .fit)
                                .cornerRadius(8)
                            
                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 50))
                                .foregroundColor(.white)
                        }
                    }
                }
                
                if let text = lesson.contentText, !text.isEmpty {
                    Text("Transcript / Summary")
                        .font(.headline)
                        .padding(.top, 4)
                    
                    Text(text)
                        .font(.body)
                        .foregroundColor(.primary)
                }
            }
            
        case .article:
            if let text = lesson.contentText {
                Text(text) // Markdown parsing would happen here in a richer app
                    .font(.body)
                    .lineSpacing(4)
            }
            
        case .file:
            VStack(alignment: .leading, spacing: 12) {
                if let urlString = lesson.contentUrl, let url = URL(string: urlString) {
                    Link(destination: url) {
                        HStack {
                            Image(systemName: "doc.fill")
                            Text("Download / Open File")
                            Spacer()
                            Image(systemName: "arrow.down.circle")
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                    }
                }
                
                if let text = lesson.contentText, !text.isEmpty {
                    Text("Explanation")
                        .font(.headline)
                    Text(text)
                        .font(.body)
                }
            }
        }
    }
}

// MARK: - Final Exam Row
struct FinalExamRow: View {
    let exam: Assessment
    @State private var showExam = false
    
    var body: some View {
        Button {
            showExam = true
        } label: {
            HStack(spacing: 16) {
                Image(systemName: "graduationcap.fill")
                    .font(.title2)
                    .foregroundColor(.white)
                    .frame(width: 50, height: 50)
                    .background(Circle().fill(Color.purple))
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(exam.title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text("Final Exam • \(exam.maxScore) pts")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showExam) {
            AssessmentQuizView(
                assessmentId: exam.id,
                assessmentTitle: exam.title
            )
        }
    }
}

// MARK: - Schedule Tab View
struct ScheduleTabView: View {
    let schedules: [CourseSchedule]
    let isLoading: Bool
    
    var body: some View {
        Group {
            if isLoading {
                ProgressView()
            } else if schedules.isEmpty {
                EmptyContentView(
                    icon: "calendar",
                    title: "No Schedule",
                    message: "Schedule will appear here when available."
                )
            } else {
                List {
                    ForEach(Array(schedules.enumerated()), id: \.offset) { index, schedule in
                        ScheduleRow(schedule: schedule)
                    }
                }
                .listStyle(.plain)
            }
        }
    }
}

// MARK: - Schedule Row
struct ScheduleRow: View {
    let schedule: CourseSchedule
    
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .center, spacing: 2) {
                Text(schedule.dayName)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.blue)
            }
            .frame(width: 70)
            .padding(.vertical, 8)
            .background(Color.blue.opacity(0.1))
            .cornerRadius(8)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("\(schedule.timeFrom) - \(schedule.timeTo)")
                    .font(.headline)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Course Info Tab View
struct CourseInfoTabView: View {
    let course: Course
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Description
                VStack(alignment: .leading, spacing: 8) {
                    Text("About this Course")
                    .font(.headline)
                    Text(course.description ?? "No description available.")
                        .foregroundColor(.secondary)
                }
                
                Divider()
                
                // Provider
                if let provider = course.provider {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Provider")
                            .font(.headline)
                        
                        NavigationLink {
                            ProviderDetailView(providerId: provider.id)
                        } label: {
                            HStack {
                                Image(systemName: provider.providerType == .school ? "building.2.fill" : "person.fill")
                                    .foregroundColor(provider.providerType == .school ? .red : .blue)
                                Text(provider.name)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.secondary)
                            }
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                        }
                    }
                }
                
                Divider()
                
                // Subject
                if let subject = course.subject {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Subject")
                            .font(.headline)
                        HStack {
                            Image(systemName: "book.fill")
                                .foregroundColor(.blue)
                            Text(subject.name)
                            if let category = subject.category {
                                Text("• \(category)")
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            .padding()
        }
    }
}

// MARK: - Empty Content View
struct EmptyContentView: View {
    let icon: String
    let title: String
    let message: String
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 50))
                .foregroundColor(.secondary)
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Full Course ViewModel
@MainActor
class FullCourseViewModel: ObservableObject {
    @Published var course: Course?
    @Published var lessons: [Lesson] = []
    @Published var schedules: [CourseSchedule] = []
    @Published var finalExams: [Assessment] = [] // Renamed from assessments to clarify usage
    
    @Published var isLoading = false
    @Published var lessonsLoading = false
    @Published var schedulesLoading = false
    @Published var error: String?
    
    private let courseService = CourseService()
    
    func loadAll(courseId: Int) async {
        isLoading = true
        error = nil
        
        do {
            course = try await courseService.getCourse(id: courseId)
        } catch {
            self.error = error.localizedDescription
        }
        
        isLoading = false
        
        // Load content in parallel
        async let lessonsTask: () = loadLessons(courseId: courseId)
        async let schedulesTask: () = loadSchedules(courseId: courseId)
        async let examsTask: () = loadFinalExams(courseId: courseId)
        
        _ = await (lessonsTask, schedulesTask, examsTask)
    }
    
    private func loadLessons(courseId: Int) async {
        lessonsLoading = true
        do {
            let allLessons = try await courseService.getCourseLessons(courseId: courseId)
            // Filter active lessons and rely on backend sort
            lessons = allLessons.filter { $0.active }
        } catch {
            // Non-critical
        }
        lessonsLoading = false
    }
    
    private func loadSchedules(courseId: Int) async {
        schedulesLoading = true
        do {
            schedules = try await courseService.getCourseSchedules(courseId: courseId)
        } catch {
            // Non-critical
        }
        schedulesLoading = false
    }
    
    private func loadFinalExams(courseId: Int) async {
        do {
            let allAssessments = try await courseService.getCourseAssessments(courseId: courseId)
            // Filter only final exams (where lessonId is null)
            finalExams = allAssessments.filter { $0.lessonId == nil }
        } catch {
            // Non-critical
        }
    }
}

// MARK: - Content Type Extensions
extension ContentType {
    var icon: String {
        switch self {
        case .video: return "play.circle.fill"
        case .article: return "doc.text.fill"
        case .file: return "doc.fill"
        }
    }
    
    var displayName: String {
        switch self {
        case .video: return "Video"
        case .article: return "Reading"
        case .file: return "File"
        }
    }
}

// MARK: - Assessment Type Extensions
extension AssessmentType {
    var icon: String {
        switch self {
        case .quiz: return "questionmark.circle.fill"
        case .test: return "doc.text.fill"
        case .assignment: return "pencil.and.outline"
        case .exam: return "graduationcap.fill"
        }
    }
    
    var displayName: String {
        switch self {
        case .quiz: return "Quiz"
        case .test: return "Test"
        case .assignment: return "Assignment"
        case .exam: return "Exam"
        }
    }
}
