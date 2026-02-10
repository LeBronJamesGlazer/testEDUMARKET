//
//  CourseDetailsView.swift
//  edum_front
//
//  Course detail view with reviews
//

import SwiftUI
import Combine
import MapKit

struct CourseDetailsView: View {
    let courseId: Int
    
    @StateObject private var viewModel = CourseDetailViewModel()
    @EnvironmentObject var enrollmentManager: EnrollmentManager
    @State private var showingEnrollmentAlert = false
    @State private var showingReviewSheet = false
    @State private var enrollmentSuccess = false
    @State private var showProviderMapSheet = false
    
    var body: some View {
        Group {
            if viewModel.loadingState.isLoading && viewModel.course == nil {
                ProgressView()
            } else if let course = viewModel.course {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Header
                        CourseHeaderView(course: course)
                        
                        // Description
                        VStack(alignment: .leading, spacing: 8) {
                            Text("About this course")
                                .font(.headline)
                            Text(course.description ?? "No description available")
                                .foregroundColor(.secondary)
                        }
                        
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
                                        Text("•")
                                            .foregroundColor(.secondary)
                                        Text(category)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }
                        
                        // Provider Section
                        if let provider = course.provider {
                            CourseProviderSection(
                                provider: provider,
                                fullProvider: viewModel.fullProvider,
                                onShowMap: { showProviderMapSheet = true }
                            )
                        }
                        
                        Divider()
                        
                        // Enrollment Section
                        EnrollmentSection(
                            course: course,
                            isEnrolled: enrollmentManager.isEnrolled(courseId: courseId),
                            isLoading: enrollmentManager.loadingState.isLoading,
                            onEnroll: handleEnroll,
                            onCancel: handleCancel
                        )
                        
                        Divider()
                        
                        // Reviews Section
                        ReviewsSection(
                            reviews: viewModel.reviews,
                            isLoading: viewModel.reviewsLoading,
                            canReview: viewModel.canReview && enrollmentManager.isEnrolled(courseId: courseId),
                            onWriteReview: { showingReviewSheet = true }
                        )
                        
                        // Course Exams Section — only shown if exams exist
                        if !viewModel.courseExams.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Course Exams")
                                    .font(.headline)
                                
                                ForEach(viewModel.courseExams) { exam in
                                    HStack(spacing: 12) {
                                        Image(systemName: "graduationcap.fill")
                                            .font(.title2)
                                            .foregroundColor(.purple)
                                            .frame(width: 44, height: 44)
                                            .background(
                                                Circle()
                                                    .fill(Color.purple.opacity(0.1))
                                            )
                                        
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(exam.title)
                                                .font(.subheadline)
                                                .fontWeight(.semibold)
                                            
                                            HStack(spacing: 6) {
                                                Text(exam.assessmentType.displayName)
                                                    .font(.caption2)
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2)
                                                    .background(Color.purple.opacity(0.1))
                                                    .foregroundColor(.purple)
                                                    .cornerRadius(4)
                                                
                                                Text("\(exam.maxScore) pts")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }
                                        }
                                        
                                        Spacer()
                                    }
                                    .padding()
                                    .background(Color(.systemGray6))
                                    .cornerRadius(12)
                                }
                            }
                        }
                    }
                    .padding()
                }
            } else if viewModel.loadingState.errorMessage != nil {
                ErrorView(
                    message: "Failed to load course",
                    retryAction: {
                        Task { await viewModel.loadCourse(id: courseId) }
                    }
                )
            } else {
                Text("Course not found")
                    .foregroundColor(.secondary)
            }
        }
        .navigationTitle("Course Details")
        .navigationBarTitleDisplayMode(.inline)
        .alert(enrollmentSuccess ? "Enrolled!" : "Cancelled", isPresented: $showingEnrollmentAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(enrollmentSuccess 
                 ? "You have successfully enrolled in this course."
                 : "Your enrollment has been cancelled.")
        }
        .alert("Error", isPresented: $enrollmentManager.showError) {
            Button("OK") { enrollmentManager.dismissError() }
        } message: {
            Text(enrollmentManager.errorMessage)
        }
        .sheet(isPresented: $showingReviewSheet) {
            CreateReviewSheet(
                courseId: courseId,
                courseTitle: viewModel.course?.title ?? ""
            ) {
                Task { await viewModel.loadReviews(courseId: courseId) }
            }
        }
        .fullScreenCover(isPresented: $showProviderMapSheet) {
            if let provider = viewModel.fullProvider {
                ProviderMapView(provider: provider)
            }
        }
        .task {
            await viewModel.loadCourse(id: courseId)
            await viewModel.loadReviews(courseId: courseId)
            await viewModel.loadCourseExams(courseId: courseId)
        }
    }
    
    private func handleEnroll() {
        Task {
            enrollmentSuccess = await enrollmentManager.enroll(
                courseId: courseId,
                courseTitle: viewModel.course?.title ?? ""
            )
            if enrollmentSuccess {
                showingEnrollmentAlert = true
            }
        }
    }
    
    private func handleCancel() {
        guard let enrollmentId = enrollmentManager.getEnrollmentId(for: courseId) else { return }
        
        Task {
            let success = await enrollmentManager.cancelEnrollment(
                enrollmentId: enrollmentId,
                courseTitle: viewModel.course?.title ?? ""
            )
            if success {
                enrollmentSuccess = false
                showingEnrollmentAlert = true
            }
        }
    }
}

// MARK: - Course Header View
struct CourseHeaderView: View {
    let course: Course
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(course.title)
                    .font(.title)
                    .fontWeight(.bold)
                
                Spacer()
                
                // Mode badge
                Text(course.courseMode.displayName)
                    .font(.caption)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(course.isOnline ? Color.blue : Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(8)
            }
            
            if course.isActive == false {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("This course is currently inactive")
                        .font(.subheadline)
                        .foregroundColor(.orange)
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(12)
    }
}

// MARK: - Enrollment Section
struct EnrollmentSection: View {
    let course: Course
    let isEnrolled: Bool
    let isLoading: Bool
    let onEnroll: () -> Void
    let onCancel: () -> Void
    
    @State private var showSubscriptionPlans = false
    
    private var appState: AppState { AppState.shared }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Enrollment")
                .font(.headline)
            
            if isEnrolled {
                // Enrolled state
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("You are enrolled in this course")
                        .foregroundColor(.green)
                }
                
                // Go to Course button
                NavigationLink {
                    FullCourseView(courseId: course.id)
                } label: {
                    HStack {
                        Image(systemName: "play.circle.fill")
                        Text("Go to Course")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                
                // Cancel enrollment option
                Button(role: .destructive) {
                    onCancel()
                } label: {
                    HStack {
                        if isLoading {
                            ProgressView()
                                .tint(.red)
                        }
                        Text("Cancel Enrollment")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.red)
                .disabled(isLoading)
                
            } else if !appState.canEnroll {
                // No subscription state
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "crown.fill")
                            .foregroundColor(.yellow)
                        Text("Subscription required")
                            .fontWeight(.medium)
                    }
                    Text("Subscribe to enroll in courses and access full content.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button {
                        showSubscriptionPlans = true
                    } label: {
                        HStack {
                            Image(systemName: "creditcard.fill")
                            Text("Buy Subscription")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .sheet(isPresented: $showSubscriptionPlans) {
                    SubscriptionPlansView()
                }
                
            } else if course.isActive == false {
                // Inactive course
                HStack {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundColor(.gray)
                    Text("Enrollment is currently unavailable")
                        .foregroundColor(.gray)
                }
            } else {
                // Can enroll state
                Button {
                    onEnroll()
                } label: {
                    HStack {
                        if isLoading {
                            ProgressView()
                                .tint(.white)
                        }
                        Text("Enroll Now")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(isLoading)
            }
        }
    }
}


// MARK: - Reviews Section
struct ReviewsSection: View {
    let reviews: [Review]
    let isLoading: Bool
    let canReview: Bool
    let onWriteReview: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Reviews")
                    .font(.headline)
                
                Spacer()
                
                if canReview {
                    Button("Write Review") {
                        onWriteReview()
                    }
                    .buttonStyle(.bordered)
                }
            }
            
            if isLoading {
                ProgressView()
            } else if reviews.isEmpty {
                Text("Be the first to review this course!")
                    .foregroundColor(.secondary)
                    .padding(.vertical)
            } else {
                ForEach(reviews) { review in
                    ReviewRow(review: review)
                    Divider()
                }
            }
        }
    }
}

// MARK: - Review Row
struct ReviewRow: View {
    let review: Review
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                // Inline star rating
                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { star in
                        Image(systemName: star <= review.rating ? "star.fill" : "star")
                            .foregroundColor(.orange)
                            .font(.caption)
                    }
                }
                Spacer()
                Text(review.formattedDate)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if let comment = review.comment {
                Text(comment)
                    .font(.body)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Error View
struct ErrorView: View {
    let message: String
    let retryAction: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundColor(.red)
            Text(message)
                .foregroundColor(.secondary)
            Button("Retry", action: retryAction)
                .buttonStyle(.bordered)
        }
    }
}

// MARK: - Create Review Sheet
struct CreateReviewSheet: View {
    let courseId: Int
    let courseTitle: String
    let onSuccess: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var rating: Int = 0
    @State private var comment: String = ""
    @State private var isSubmitting = false
    @State private var showError = false
    @State private var errorMessage = ""
    
    private let reviewService = ReviewService()
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Rating") {
                    HStack(spacing: 8) {
                        ForEach(1...5, id: \.self) { star in
                            Button {
                                rating = star
                            } label: {
                                Image(systemName: star <= rating ? "star.fill" : "star")
                                    .foregroundColor(.orange)
                                    .font(.title)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
                
                Section("Your Review") {
                    TextEditor(text: $comment)
                        .frame(minHeight: 100)
                }
            }
            .navigationTitle("Write Review")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Submit") {
                        submitReview()
                    }
                    .disabled(rating == 0 || comment.isEmpty || isSubmitting)
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK") {}
            } message: {
                Text(errorMessage)
            }
        }
    }
    
    private func submitReview() {
        isSubmitting = true
        
        Task {
            do {
                _ = try await reviewService.createReview(
                    courseId: courseId,
                    rating: rating,
                    comment: comment
                )
                onSuccess()
                dismiss()
            } catch let error as NetworkError {
                switch error {
                case .unauthorized:
                    // Session expired
                    errorMessage = "Session expired. Please login again."
                    AppState.shared.clearUser()
                    TokenManager.shared.clearToken()
                case .conflict:
                    // Already reviewed this course
                    errorMessage = "You have already reviewed this course."
                case .forbidden:
                    errorMessage = "You must be enrolled in this course to write a review."
                case .notFound:
                    errorMessage = "Course not found."
                default:
                    errorMessage = error.localizedDescription
                }
                showError = true
            } catch {
                errorMessage = error.localizedDescription
                showError = true
            }
            isSubmitting = false
        }
    }
}

// MARK: - Course Detail ViewModel
@MainActor
class CourseDetailViewModel: ObservableObject {
    @Published var course: Course?
    @Published var fullProvider: Provider?
    @Published var reviews: [Review] = []
    @Published var courseExams: [Assessment] = []
    @Published var loadingState: LoadingState = .idle
    @Published var reviewsLoading = false
    
    private let courseService = CourseService()
    private let reviewService = ReviewService()
    private let providerService = ProviderService()
    
    var canReview: Bool {
        AppState.shared.canWriteReview
    }
    
    func loadCourse(id: Int) async {
        loadingState = .loading
        
        do {
            course = try await courseService.getCourse(id: id)
            loadingState = .success
            
            // Load full provider for map functionality
            if let providerId = course?.provider?.id {
                await loadProvider(id: providerId)
            }
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
    
    func loadProvider(id: Int) async {
        do {
            fullProvider = try await providerService.getProvider(id: id)
        } catch {
            // Non-critical
        }
    }
    
    func loadReviews(courseId: Int) async {
        reviewsLoading = true
        
        do {
            reviews = try await reviewService.getCourseReviews(courseId: courseId)
        } catch {
            // Non-critical error
        }
        
        reviewsLoading = false
    }
    
    func loadCourseExams(courseId: Int) async {
        do {
            let all = try await CourseService().getCourseAssessments(courseId: courseId)
            courseExams = all.filter { $0.lessonId == nil }
        } catch {
            // Non-critical
        }
    }
}

// MARK: - Course Provider Section
struct CourseProviderSection: View {
    let provider: ProviderSummary
    let fullProvider: Provider?
    let onShowMap: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Provider")
                .font(.headline)
            
            HStack(spacing: 12) {
                // Provider icon
                Image(systemName: provider.providerType == .school ? "building.2.fill" : "person.fill")
                    .font(.title2)
                    .foregroundColor(provider.providerType == .school ? .red : .blue)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(provider.providerType == .school ? Color.red.opacity(0.1) : Color.blue.opacity(0.1))
                    )
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(provider.name)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    
                    Text(provider.providerType.displayName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Navigate to provider button
                NavigationLink {
                    ProviderDetailView(providerId: provider.id)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
            
            // Action buttons
            HStack(spacing: 12) {
                // View Provider Details
                NavigationLink {
                    ProviderDetailView(providerId: provider.id)
                } label: {
                    HStack {
                        Image(systemName: "info.circle.fill")
                        Text("View Provider")
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.blue.opacity(0.1))
                    .foregroundColor(.blue)
                    .cornerRadius(10)
                }
                
                // On Map Button
                if fullProvider?.hasLocation == true {
                    Button {
                        onShowMap()
                    } label: {
                        HStack {
                            Image(systemName: "map.fill")
                            Text("On Map")
                        }
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.green.opacity(0.1))
                        .foregroundColor(.green)
                        .cornerRadius(10)
                    }
                }
            }
        }
    }
}
