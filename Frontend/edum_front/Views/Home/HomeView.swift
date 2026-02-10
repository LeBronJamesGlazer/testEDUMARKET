//
//  HomeView.swift
//  edum_front
//
//  Course catalog home view — redesigned with sections
//

import SwiftUI
import Combine

struct HomeView: View {
    @StateObject private var viewModel = HomeViewModel()
    @State private var searchText = ""
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if viewModel.loadingState.isLoading && viewModel.courses.isEmpty {
                    Spacer(minLength: 200)
                    ProgressView()
                    Spacer(minLength: 200)
                } else {
                    // Hero Banner
                    heroBanner
                        .padding(.bottom, 8)
                    
                    // Top Providers Section
                    if !viewModel.topProviders.isEmpty {
                        topProvidersSection
                            .padding(.bottom, 16)
                    }
                    
                    // Courses By Subject
                    if viewModel.coursesBySubject.isEmpty && viewModel.courses.isEmpty {
                        EmptyCourseListView()
                    } else {
                        courseSections
                    }
                }
            }
        }
        .navigationTitle("Discover")
        .searchable(text: $searchText, prompt: "Search courses")
        .refreshable {
            await viewModel.loadAll()
        }
        .task {
            await viewModel.loadAll()
        }
        .overlay {
            // Search results overlay
            if !searchText.isEmpty {
                searchResultsOverlay
            }
        }
    }
    
    // MARK: - Hero Banner
    private var heroBanner: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(
                colors: [Color.blue, Color.purple.opacity(0.8)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(height: 160)
            .cornerRadius(16)
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Start Learning Today")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Browse courses from top tutors and schools")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.9))
            }
            .padding(20)
        }
        .padding(.horizontal)
        .shadow(color: .blue.opacity(0.2), radius: 10, y: 5)
    }
    
    // MARK: - Top Providers
    private var topProvidersSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Top Providers")
                    .font(.title3)
                    .fontWeight(.bold)
                
                Spacer()
            }
            .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(viewModel.topProviders) { provider in
                        NavigationLink {
                            ProviderDetailView(providerId: provider.id)
                        } label: {
                            ProviderCard(provider: provider)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
        }
    }
    
    // MARK: - Course Sections by Subject
    private var courseSections: some View {
        LazyVStack(alignment: .leading, spacing: 20) {
            // Ungrouped courses (no subject)
            let ungrouped = viewModel.courses.filter { $0.subject == nil }
            
            ForEach(viewModel.subjectNames, id: \.self) { subjectName in
                if let courses = viewModel.coursesBySubject[subjectName], !courses.isEmpty {
                    courseSection(title: subjectName, courses: courses)
                }
            }
            
            if !ungrouped.isEmpty {
                courseSection(title: "Other", courses: ungrouped)
            }
        }
        .padding(.bottom, 40)
    }
    
    private func courseSection(title: String, courses: [CourseListItem]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3)
                .fontWeight(.bold)
                .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(courses) { course in
                        NavigationLink {
                            CourseDetailsView(courseId: course.id)
                        } label: {
                            HomeCourseCard(course: course)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
        }
    }
    
    // MARK: - Search Results Overlay
    private var searchResultsOverlay: some View {
        let filtered = viewModel.filteredCourses(searchText: searchText)
        return List {
            if filtered.isEmpty {
                ContentUnavailableView("No Results", systemImage: "magnifyingglass", description: Text("No courses match \"\(searchText)\""))
            } else {
                ForEach(filtered) { course in
                    NavigationLink {
                        CourseDetailsView(courseId: course.id)
                    } label: {
                        HStack {
                            Image(systemName: "book.fill")
                                .foregroundColor(.purple)
                            VStack(alignment: .leading) {
                                Text(course.title).font(.headline)
                                if let subject = course.subject {
                                    Text(subject.name)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .background(Color(.systemBackground))
    }
}

// MARK: - Provider Card
struct ProviderCard: View {
    let provider: ProviderListItem
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: provider.providerType == .tutor ? "person.circle.fill" : "building.2.crop.circle.fill")
                .font(.system(size: 36))
                .foregroundColor(provider.providerType == .tutor ? .blue : .red)
                .frame(width: 56, height: 56)
                .background(
                    Circle()
                        .fill(provider.providerType == .tutor ? Color.blue.opacity(0.1) : Color.red.opacity(0.1))
                )
            
            Text(provider.name)
                .font(.caption)
                .fontWeight(.medium)
                .lineLimit(1)
            
            if let rating = provider.rating {
                HStack(spacing: 2) {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                        .font(.system(size: 10))
                    Text(String(format: "%.1f", rating))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .frame(width: 90)
        .padding(.vertical, 12)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

// MARK: - Course Card
struct HomeCourseCard: View {
    let course: CourseListItem
    
    private var modeColor: Color {
        switch course.mode.lowercased() {
        case "online": return .blue
        case "offline": return .green
        default: return .orange
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Subject badge
            if let subject = course.subject {
                Text(subject.name)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.purple.opacity(0.15))
                    .foregroundColor(.purple)
                    .cornerRadius(4)
            }
            
            Text(course.title)
                .font(.subheadline)
                .fontWeight(.semibold)
                .lineLimit(2)
                .foregroundColor(.primary)
            
            Spacer()
            
            HStack {
                Text(course.mode.capitalized)
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(modeColor.opacity(0.15))
                    .foregroundColor(modeColor)
                    .cornerRadius(4)
                
                Spacer()
                
                if !course.isActive {
                    Image(systemName: "exclamationmark.circle")
                        .foregroundColor(.orange)
                        .font(.caption)
                }
            }
        }
        .padding(12)
        .frame(width: 180, height: 120)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

// MARK: - Empty Course List View
struct EmptyCourseListView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "books.vertical")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("No courses available")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Check back later!")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

// MARK: - Home ViewModel
@MainActor
class HomeViewModel: ObservableObject {
    @Published var courses: [CourseListItem] = []
    @Published var topProviders: [ProviderListItem] = []
    @Published var loadingState: LoadingState = .idle
    
    private let courseService = CourseService()
    private let providerService = ProviderService()
    
    /// Courses grouped by subject name
    var coursesBySubject: [String: [CourseListItem]] {
        var grouped: [String: [CourseListItem]] = [:]
        for course in courses {
            if let subject = course.subject {
                grouped[subject.name, default: []].append(course)
            }
        }
        return grouped
    }
    
    /// Ordered subject names for consistent display
    var subjectNames: [String] {
        Array(Set(courses.compactMap { $0.subject?.name })).sorted()
    }
    
    func loadAll() async {
        loadingState = .loading
        
        do {
            // Load providers for Top Providers section
            let providers = try await providerService.listProviders()
            topProviders = providers
                .sorted { ($0.rating ?? 0) > ($1.rating ?? 0) }
                .prefix(10)
                .map { $0 }
            
            // Load courses from all providers
            var allCourses: [CourseListItem] = []
            for provider in providers {
                let providerCourses = try await providerService.getProviderCourses(providerId: provider.id)
                allCourses.append(contentsOf: providerCourses)
            }
            
            // Deduplicate by id
            var seen = Set<Int>()
            courses = allCourses.filter { seen.insert($0.id).inserted }
            
            loadingState = .success
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
    
    func filteredCourses(searchText: String) -> [CourseListItem] {
        if searchText.isEmpty {
            return courses
        }
        return courses.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            ($0.subject?.name.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }
}
