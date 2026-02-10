//
//  SearchView.swift
//  edum_front
//
//  Search screen with providers + courses, sort/filter, and floating map button
//

import SwiftUI
import Combine

// MARK: - Search Tab
enum SearchTab: String, CaseIterable {
    case providers = "Providers"
    case courses = "Courses"
}

// MARK: - Search View
struct SearchView: View {
    @StateObject private var viewModel = SearchViewModel()
    @State private var showMapSheet = false
    @State private var showSortSheet = false
    @State private var showFilterSheet = false
    @State private var showCourseSortSheet = false
    @State private var showCourseFilterSheet = false
    @State private var searchText = ""
    @State private var selectedTab: SearchTab = .providers
    
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            VStack(spacing: 0) {
                // Search Bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField(selectedTab == .providers ? "Search tutors, schools..." : "Search courses...", text: $searchText)
                        .textFieldStyle(.plain)
                        .onChange(of: searchText) { _, newValue in
                            viewModel.searchQuery = newValue
                        }
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                            viewModel.searchQuery = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(12)
                .background(Color(.systemGray6))
                .cornerRadius(10)
                .padding(.horizontal)
                .padding(.top, 8)
                
                // Segmented Picker
                Picker("Search", selection: $selectedTab) {
                    ForEach(SearchTab.allCases, id: \.self) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 8)
                
                // Sort & Filter Buttons (only for providers)
                if selectedTab == .providers {
                    HStack(spacing: 12) {
                        Button {
                            showSortSheet = true
                        } label: {
                            HStack {
                                Image(systemName: "arrow.up.arrow.down")
                                Text(viewModel.currentSort.displayName)
                            }
                            .font(.subheadline)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                        }
                        
                        Button {
                            showFilterSheet = true
                        } label: {
                            HStack {
                                Image(systemName: "line.3.horizontal.decrease.circle")
                                Text(viewModel.currentFilter.displayName)
                                if viewModel.hasActiveFilters {
                                    Circle()
                                        .fill(.blue)
                                        .frame(width: 6, height: 6)
                                }
                            }
                            .font(.subheadline)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                        }
                        
                        Spacer()
                        
                        Text("\(viewModel.filteredProviders.count) results")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                } else {
                    // Course Sort & Filter Buttons — matching provider layout
                    HStack(spacing: 12) {
                        Button {
                            showCourseSortSheet = true
                        } label: {
                            HStack {
                                Image(systemName: "arrow.up.arrow.down")
                                Text(viewModel.currentCourseSort.displayName)
                            }
                            .font(.subheadline)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                        }
                        
                        Button {
                            showCourseFilterSheet = true
                        } label: {
                            HStack {
                                Image(systemName: "line.3.horizontal.decrease.circle")
                                Text("Filters")
                                if viewModel.hasCourseActiveFilters {
                                    Circle()
                                        .fill(.blue)
                                        .frame(width: 6, height: 6)
                                }
                            }
                            .font(.subheadline)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                        }
                        
                        Spacer()
                        
                        Text("\(viewModel.filteredCourses.count) results")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }
                
                Divider()
                
                // Results
                if selectedTab == .providers {
                    providerResultsView
                } else {
                    courseResultsView
                }
            }
            
            // Floating Map Button
            if selectedTab == .providers {
                Button {
                    showMapSheet = true
                } label: {
                    HStack {
                        Image(systemName: "map.fill")
                        Text("Map")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                    .background(
                        Capsule()
                            .fill(Color.blue)
                            .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
                    )
                }
                .padding(.trailing, 16)
                .padding(.bottom, 16)
            }
        }
        .navigationTitle("Search")
        .sheet(isPresented: $showSortSheet) {
            SortOptionsSheet(
                selectedSort: $viewModel.currentSort,
                onDismiss: { showSortSheet = false }
            )
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showFilterSheet) {
            FilterOptionsSheet(
                selectedFilter: $viewModel.currentFilter,
                selectedCity: $viewModel.selectedCity,
                cities: viewModel.availableCities,
                onDismiss: { showFilterSheet = false }
            )
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showCourseSortSheet) {
            CourseSortOptionsSheet(
                selectedSort: $viewModel.currentCourseSort,
                onDismiss: { showCourseSortSheet = false }
            )
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showCourseFilterSheet) {
            CourseFilterOptionsSheet(
                selectedSubject: $viewModel.selectedSubjectFilter,
                selectedMode: $viewModel.selectedModeFilter,
                subjects: viewModel.availableSubjects,
                onDismiss: { showCourseFilterSheet = false }
            )
            .presentationDetents([.medium])
        }
        .fullScreenCover(isPresented: $showMapSheet) {
            FullScreenMapView()
        }
        .refreshable {
            if selectedTab == .providers {
                await viewModel.loadProviders()
            } else {
                await viewModel.loadCourses()
            }
        }
        .task {
            await viewModel.loadProviders()
            await viewModel.loadCourses()
        }
    }
    
    // MARK: - Provider Results
    @ViewBuilder
    private var providerResultsView: some View {
        if viewModel.loadingState.isLoading && viewModel.providers.isEmpty {
            Spacer()
            ProgressView("Loading...")
            Spacer()
        } else if viewModel.filteredProviders.isEmpty {
            Spacer()
            VStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 50))
                    .foregroundColor(.secondary)
                Text("No providers found")
                    .font(.headline)
                Text("Try adjusting your search or filters")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            Spacer()
        } else {
            List {
                ForEach(viewModel.filteredProviders) { provider in
                    NavigationLink {
                        ProviderDetailView(providerId: provider.id)
                    } label: {
                        ProviderSearchRow(provider: provider)
                    }
                }
            }
            .listStyle(.plain)
        }
    }
    
    // MARK: - Course Results
    @ViewBuilder
    private var courseResultsView: some View {
        if viewModel.courseLoadingState.isLoading && viewModel.courses.isEmpty {
            Spacer()
            ProgressView("Loading courses...")
            Spacer()
        } else if viewModel.filteredCourses.isEmpty {
            Spacer()
            VStack(spacing: 12) {
                Image(systemName: "book.closed")
                    .font(.system(size: 50))
                    .foregroundColor(.secondary)
                Text("No courses found")
                    .font(.headline)
                Text("Try a different search term")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            Spacer()
        } else {
            List {
                ForEach(viewModel.filteredCourses) { course in
                    NavigationLink {
                        CourseDetailsView(courseId: course.id)
                    } label: {
                        CourseSearchRow(course: course)
                    }
                }
            }
            .listStyle(.plain)
        }
    }
}

// MARK: - Course Search Row
struct CourseSearchRow: View {
    let course: CourseListItem
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "book.fill")
                .font(.title2)
                .foregroundColor(.purple)
                .frame(width: 44, height: 44)
                .background(
                    Circle()
                        .fill(Color.purple.opacity(0.1))
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(course.title)
                    .font(.headline)
                
                HStack(spacing: 6) {
                    if let subject = course.subject {
                        Text(subject.name)
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.1))
                            .foregroundColor(.blue)
                            .cornerRadius(4)
                    }
                    
                    Text(course.mode.capitalized)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            if course.isActive {
                Circle()
                    .fill(.green)
                    .frame(width: 8, height: 8)
            }
            
            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
                .font(.caption)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Provider Search Row
struct ProviderSearchRow: View {
    let provider: ProviderListItem
    
    var body: some View {
        HStack(spacing: 12) {
            // Icon
            Image(systemName: provider.providerType == .tutor ? "person.fill" : "building.2.fill")
                .font(.title2)
                .foregroundColor(provider.providerType == .tutor ? .blue : .red)
                .frame(width: 44, height: 44)
                .background(
                    Circle()
                        .fill(provider.providerType == .tutor ? Color.blue.opacity(0.1) : Color.red.opacity(0.1))
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(provider.name)
                    .font(.headline)
                
                HStack {
                    Text(provider.providerType.displayName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if let city = provider.city {
                        Text("•")
                            .foregroundColor(.secondary)
                        Text(city)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                if let count = provider.reviewsCount, count > 0 {
                    HStack(spacing: 2) {
                        Image(systemName: "star.fill")
                            .foregroundColor(.yellow)
                            .font(.caption)
                        if let rating = provider.rating {
                            Text(String(format: "%.1f", rating))
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                        Text("(\(count))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
                .font(.caption)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Sort Options (Providers)
enum SortOption: CaseIterable {
    case nameAsc, nameDesc, ratingHigh, ratingLow
    
    var displayName: String {
        switch self {
        case .nameAsc: return "Name A-Z"
        case .nameDesc: return "Name Z-A"
        case .ratingHigh: return "Rating (High)"
        case .ratingLow: return "Rating (Low)"
        }
    }
}

// MARK: - Sort Options (Courses)
enum CourseSortOption: CaseIterable {
    case nameAsc, nameDesc
    
    var displayName: String {
        switch self {
        case .nameAsc: return "Name A-Z"
        case .nameDesc: return "Name Z-A"
        }
    }
}

// MARK: - Filter Option
enum ProviderFilterOption: CaseIterable {
    case all, tutors, schools
    
    var displayName: String {
        switch self {
        case .all: return "All"
        case .tutors: return "Tutors"
        case .schools: return "Schools"
        }
    }
}

// MARK: - Sort Options Sheet
struct SortOptionsSheet: View {
    @Binding var selectedSort: SortOption
    var onDismiss: () -> Void
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(SortOption.allCases, id: \.self) { option in
                    Button {
                        selectedSort = option
                        onDismiss()
                    } label: {
                        HStack {
                            Text(option.displayName)
                                .foregroundColor(.primary)
                            Spacer()
                            if selectedSort == option {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Sort By")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { onDismiss() }
                }
            }
        }
    }
}

// MARK: - Filter Options Sheet
struct FilterOptionsSheet: View {
    @Binding var selectedFilter: ProviderFilterOption
    @Binding var selectedCity: String?
    let cities: [String]
    var onDismiss: () -> Void
    
    var body: some View {
        NavigationStack {
            List {
                // Provider Type
                Section("Provider Type") {
                    ForEach(ProviderFilterOption.allCases, id: \.self) { option in
                        Button {
                            selectedFilter = option
                        } label: {
                            HStack {
                                Text(option.displayName)
                                    .foregroundColor(.primary)
                                Spacer()
                                if selectedFilter == option {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }
                
                // City Filter
                Section("City") {
                    Button {
                        selectedCity = nil
                    } label: {
                        HStack {
                            Text("All Cities")
                                .foregroundColor(.primary)
                            Spacer()
                            if selectedCity == nil {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                    
                    ForEach(cities, id: \.self) { city in
                        Button {
                            selectedCity = city
                        } label: {
                            HStack {
                                Text(city)
                                    .foregroundColor(.primary)
                                Spacer()
                                if selectedCity == city {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Reset") {
                        selectedFilter = .all
                        selectedCity = nil
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { onDismiss() }
                }
            }
        }
    }
}

// MARK: - Course Sort Options Sheet
struct CourseSortOptionsSheet: View {
    @Binding var selectedSort: CourseSortOption
    var onDismiss: () -> Void
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(CourseSortOption.allCases, id: \.self) { option in
                    Button {
                        selectedSort = option
                        onDismiss()
                    } label: {
                        HStack {
                            Text(option.displayName)
                                .foregroundColor(.primary)
                            Spacer()
                            if selectedSort == option {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Sort By")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { onDismiss() }
                }
            }
        }
    }
}

// MARK: - Course Filter Options Sheet
struct CourseFilterOptionsSheet: View {
    @Binding var selectedSubject: String?
    @Binding var selectedMode: String
    let subjects: [String]
    var onDismiss: () -> Void
    
    var body: some View {
        NavigationStack {
            List {
                // Subject
                Section("Subject") {
                    Button {
                        selectedSubject = nil
                    } label: {
                        HStack {
                            Text("All Subjects")
                                .foregroundColor(.primary)
                            Spacer()
                            if selectedSubject == nil {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                    
                    ForEach(subjects, id: \.self) { subject in
                        Button {
                            selectedSubject = subject
                        } label: {
                            HStack {
                                Text(subject)
                                    .foregroundColor(.primary)
                                Spacer()
                                if selectedSubject == subject {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }
                
                // Mode
                Section("Mode") {
                    ForEach(["All", "online", "offline"], id: \.self) { mode in
                        Button {
                            selectedMode = mode
                        } label: {
                            HStack {
                                Text(mode == "All" ? "All Modes" : mode.capitalized)
                                    .foregroundColor(.primary)
                                Spacer()
                                if selectedMode == mode {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Reset") {
                        selectedSubject = nil
                        selectedMode = "All"
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { onDismiss() }
                }
            }
        }
    }
}

// MARK: - Search ViewModel
@MainActor
class SearchViewModel: ObservableObject {
    @Published var providers: [ProviderListItem] = []
    @Published var courses: [CourseListItem] = []
    @Published var loadingState: LoadingState = .idle
    @Published var courseLoadingState: LoadingState = .idle
    @Published var searchQuery = ""
    @Published var currentSort: SortOption = .nameAsc
    @Published var currentFilter: ProviderFilterOption = .all
    @Published var selectedCity: String? = nil
    @Published var currentCourseSort: CourseSortOption = .nameAsc
    @Published var selectedSubjectFilter: String? = nil
    @Published var selectedModeFilter: String = "All"
    
    private let providerService = ProviderService()
    
    var hasActiveFilters: Bool {
        currentFilter != .all || selectedCity != nil
    }
    
    var hasCourseActiveFilters: Bool {
        selectedSubjectFilter != nil || selectedModeFilter != "All"
    }
    
    var availableCities: [String] {
        let cities = providers.compactMap { $0.city }
        return Array(Set(cities)).sorted()
    }
    
    var availableSubjects: [String] {
        Array(Set(courses.compactMap { $0.subject?.name })).sorted()
    }
    
    var filteredProviders: [ProviderListItem] {
        var result = providers
        
        // Apply search
        if !searchQuery.isEmpty {
            result = result.filter {
                $0.name.localizedCaseInsensitiveContains(searchQuery) ||
                ($0.city?.localizedCaseInsensitiveContains(searchQuery) ?? false)
            }
        }
        
        // Apply type filter
        switch currentFilter {
        case .all: break
        case .tutors:
            result = result.filter { $0.providerType == .tutor }
        case .schools:
            result = result.filter { $0.providerType == .school }
        }
        
        // Apply city filter
        if let city = selectedCity {
            result = result.filter { $0.city == city }
        }
        
        // Apply sort
        switch currentSort {
        case .nameAsc:
            result.sort(by: { $0.name < $1.name })
        case .nameDesc:
            result.sort(by: { $0.name > $1.name })
        case .ratingHigh:
            result.sort(by: { ($0.rating ?? 0) > ($1.rating ?? 0) })
        case .ratingLow:
            result.sort(by: { ($0.rating ?? 0) < ($1.rating ?? 0) })
        }
        
        return result
    }
    
    var filteredCourses: [CourseListItem] {
        var result = courses
        
        // Text search
        if !searchQuery.isEmpty {
            result = result.filter {
                $0.title.localizedCaseInsensitiveContains(searchQuery) ||
                ($0.subject?.name.localizedCaseInsensitiveContains(searchQuery) ?? false)
            }
        }
        
        // Subject filter
        if let subject = selectedSubjectFilter {
            result = result.filter { $0.subject?.name == subject }
        }
        
        // Mode filter
        if selectedModeFilter != "All" {
            result = result.filter { $0.mode.lowercased() == selectedModeFilter.lowercased() }
        }
        
        // Sort
        switch currentCourseSort {
        case .nameAsc:
            result.sort(by: { $0.title < $1.title })
        case .nameDesc:
            result.sort(by: { $0.title > $1.title })
        }
        
        return result
    }
    
    func loadProviders() async {
        loadingState = .loading
        
        do {
            providers = try await providerService.listProviders()
            loadingState = .success
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }
    
    func loadCourses() async {
        courseLoadingState = .loading
        
        do {
            // Fetch courses from all providers
            let allProviders = try await providerService.listProviders()
            var allCourses: [CourseListItem] = []
            
            for provider in allProviders {
                let providerCourses = try await providerService.getProviderCourses(providerId: provider.id)
                allCourses.append(contentsOf: providerCourses)
            }
            
            // Deduplicate by id
            var seen = Set<Int>()
            courses = allCourses.filter { seen.insert($0.id).inserted }
            
            courseLoadingState = .success
        } catch {
            courseLoadingState = .error(error.localizedDescription)
        }
    }
}
