//
//  ProviderDetailView.swift
//  edum_front
//
//  Provider detail view (for both SCHOOL and TUTOR types)
//

import SwiftUI
import Combine
import MapKit

struct ProviderDetailView: View {
    let providerId: Int
    @StateObject private var viewModel = ProviderDetailViewModel()
    @State private var showMapSheet = false
    @State private var showCoursesSheet = false
    @State private var showReviewsSheet = false
    
    var body: some View {
        Group {
            if viewModel.loadingState.isLoading && viewModel.provider == nil {
                ProgressView()
            } else if let provider = viewModel.provider {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Header
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: provider.isSchool ? "building.2.fill" : "person.fill")
                                    .font(.system(size: 60))
                                    .foregroundColor(provider.isSchool ? .red : .blue)
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(provider.name)
                                        .font(.title2)
                                        .fontWeight(.bold)
                                    
                                    // Type badge
                                    Text(provider.providerType.displayName)
                                        .font(.caption)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(provider.isSchool ? Color.red.opacity(0.2) : Color.blue.opacity(0.2))
                                        .foregroundColor(provider.isSchool ? .red : .blue)
                                        .cornerRadius(4)
                                    
                                    if let city = provider.city {
                                        HStack {
                                            Image(systemName: "mappin.circle.fill")
                                                .foregroundColor(.secondary)
                                            Text(city)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                }
                                
                                Spacer()
                            }
                            
                            // Rating
                            HStack(spacing: 4) {
                                if let count = provider.reviewsCount, count > 0 {
                                    Image(systemName: "star.fill")
                                        .foregroundColor(.yellow)
                                    if let rating = provider.rating {
                                        Text(String(format: "%.1f", rating))
                                            .fontWeight(.semibold)
                                    }
                                    Text("(\(count) \(count == 1 ? "review" : "reviews"))")
                                        .foregroundColor(.secondary)
                                } else {
                                    Image(systemName: "star")
                                        .foregroundColor(.secondary)
                                    Text("No reviews yet")
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding()
                        .background(provider.isSchool ? Color.red.opacity(0.1) : Color.blue.opacity(0.1))
                        .cornerRadius(12)
                        
                        // Action Buttons
                        VStack(spacing: 12) {
                            // On Map Button
                            if provider.hasLocation {
                                Button {
                                    showMapSheet = true
                                } label: {
                                    HStack {
                                        Image(systemName: "map.fill")
                                        Text("View on Map")
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                    }
                                    .padding()
                                    .background(Color.blue)
                                    .foregroundColor(.white)
                                    .cornerRadius(12)
                                }
                            }
                            
                            // Courses Button
                            Button {
                                showCoursesSheet = true
                            } label: {
                                HStack {
                                    Image(systemName: "book.fill")
                                    Text("View Courses")
                                    Spacer()
                                    if viewModel.courses.count > 0 {
                                        Text("\(viewModel.courses.count)")
                                            .font(.caption)
                                            .fontWeight(.semibold)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(Color.white.opacity(0.3))
                                            .cornerRadius(12)
                                    }
                                    Image(systemName: "chevron.right")
                                }
                                .padding()
                                .background(Color.green)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                            }
                            
                            // Reviews Button
                            Button {
                                showReviewsSheet = true
                            } label: {
                                HStack {
                                    Image(systemName: "star.fill")
                                    Text("View Reviews")
                                    Spacer()
                                    if viewModel.providerReviews.count > 0 {
                                        Text("\(viewModel.providerReviews.count)")
                                            .font(.caption)
                                            .fontWeight(.semibold)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(Color.white.opacity(0.3))
                                            .cornerRadius(12)
                                    }
                                    Image(systemName: "chevron.right")
                                }
                                .padding()
                                .background(Color.orange)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                            }
                        }
                        
                        // Bio
                        if let bio = provider.bioShort {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("About")
                                    .font(.headline)
                                Text(bio)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        // Location Info
                        if provider.hasLocation {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Location")
                                    .font(.headline)
                                if let city = provider.city {
                                    HStack {
                                        Image(systemName: "mappin.circle")
                                            .foregroundColor(.blue)
                                        Text(city)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }
                    }
                    .padding()
                }
            } else if viewModel.loadingState.errorMessage != nil {
                VStack {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(.red)
                    Text("Failed to load provider")
                        .foregroundColor(.secondary)
                    Button("Retry") {
                        Task { await viewModel.loadProvider(id: providerId) }
                    }
                }
            } else {
                Text("Provider not found")
                    .foregroundColor(.secondary)
            }
        }
        .navigationTitle(viewModel.provider?.providerType.displayName ?? "Provider")
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showMapSheet) {
            if let provider = viewModel.provider {
                ProviderMapView(provider: provider)
            }
        }
        .sheet(isPresented: $showCoursesSheet) {
            ProviderCoursesSheet(
                provider: viewModel.provider,
                courses: viewModel.courses,
                isLoading: viewModel.coursesLoading
            )
            .presentationDetents([.large])
        }
        .sheet(isPresented: $showReviewsSheet) {
            ProviderReviewsSheet(
                provider: viewModel.provider,
                providerReviews: viewModel.providerReviews,
                isLoading: viewModel.reviewsLoading
            )
            .presentationDetents([.large])
        }
        .task {
            await viewModel.loadProvider(id: providerId)
            await viewModel.loadCourses(providerId: providerId)
            await viewModel.loadReviews(providerId: providerId)
        }
    }
}

// MARK: - Provider Courses Sheet
struct ProviderCoursesSheet: View {
    let provider: Provider?
    let courses: [CourseListItem]
    let isLoading: Bool
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading courses...")
                } else if courses.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "book")
                            .font(.system(size: 60))
                            .foregroundColor(.secondary)
                        Text("No courses available")
                            .font(.headline)
                        Text("This provider has no courses yet")
                            .foregroundColor(.secondary)
                    }
                } else {
                    List {
                        ForEach(courses) { course in
                            NavigationLink {
                                CourseDetailsView(courseId: course.id)
                            } label: {
                                CourseListRow(course: course)
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("\(provider?.name ?? "Provider") Courses")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Course List Row
struct CourseListRow: View {
    let course: CourseListItem
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "book.closed.fill")
                .font(.title2)
                .foregroundColor(.blue)
                .frame(width: 44, height: 44)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(8)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(course.title)
                    .font(.headline)
                
                HStack {
                    let isOnline = course.courseMode == .online
                    Text(course.courseMode.displayName)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(isOnline ? Color.green.opacity(0.2) : Color.orange.opacity(0.2))
                        .foregroundColor(isOnline ? .green : .orange)
                        .cornerRadius(4)
                    
                    if let subject = course.subject {
                        Text(subject.name)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Spacer()
            
            if !course.isActive {
                Text("Inactive")
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
        .padding(.vertical, 4)
    }
    
    private var isOnline: Bool {
        course.courseMode == .online
    }
}

// MARK: - Provider Detail ViewModel
@MainActor
class ProviderDetailViewModel: ObservableObject {
    @Published var provider: Provider?
    @Published var courses: [CourseListItem] = []
    @Published var providerReviews: [ProviderReview] = []
    @Published var loadingState: LoadingState = .idle
    @Published var coursesLoading = false
    @Published var reviewsLoading = false
    
    private let providerService = ProviderService()
    private let reviewService = ReviewService()
    
    func loadProvider(id: Int) async {
        loadingState = .loading
        
        do {
            provider = try await providerService.getProvider(id: id)
            loadingState = .success
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
    
    func loadCourses(providerId: Int) async {
        coursesLoading = true
        
        do {
            courses = try await providerService.getProviderCourses(providerId: providerId)
        } catch {
            // Non-critical
        }
        
        coursesLoading = false
    }
    
    func loadReviews(providerId: Int) async {
        reviewsLoading = true
        
        // Aggregate reviews from all provider courses
        var allReviews: [ProviderReview] = []
        
        for course in courses {
            do {
                let courseReviews = try await reviewService.getCourseReviews(courseId: course.id)
                for review in courseReviews {
                    let providerReview = ProviderReview(
                        id: review.id,
                        review: review,
                        courseTitle: course.title
                    )
                    allReviews.append(providerReview)
                }
            } catch {
                // Continue with other courses
            }
        }
        
        // Sort by date descending
        providerReviews = allReviews.sorted { $0.review.createdAt > $1.review.createdAt }
        
        reviewsLoading = false
    }
}

// MARK: - Provider Reviews Sheet
struct ProviderReviewsSheet: View {
    let provider: Provider?
    let providerReviews: [ProviderReview]
    let isLoading: Bool
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading reviews...")
                } else if providerReviews.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "star")
                            .font(.system(size: 60))
                            .foregroundColor(.secondary)
                        Text("No reviews yet")
                            .font(.headline)
                        Text("Reviews from enrolled students will appear here")
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    List {
                        ForEach(providerReviews) { review in
                            ProviderReviewRow(providerReview: review)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("\(provider?.name ?? "Provider") Reviews")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Provider Review Row
struct ProviderReviewRow: View {
    let providerReview: ProviderReview
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Course name
            Text(providerReview.courseTitle)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.blue)
            
            HStack {
                // Rating stars
                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { star in
                        Image(systemName: star <= providerReview.rating ? "star.fill" : "star")
                            .foregroundColor(.orange)
                            .font(.caption)
                    }
                }
                
                Spacer()
                
                Text(providerReview.formattedDate)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if let comment = providerReview.comment, !comment.isEmpty {
                Text(comment)
                    .font(.subheadline)
            }
            
            Text("— \(providerReview.user.fullName)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}
