import SwiftUI

struct MarketplaceView: View {
    @State private var courses: [Course] = []
    @State private var tutors: [Provider] = []
    @State private var schools: [Provider] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    let currentUserId: Int 
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if isLoading {
                        ProgressView("Loading Marketplace...")
                            .frame(maxWidth: .infinity)
                            .padding(.top, 50)
                    } else if let error = errorMessage {
                        VStack {
                            Text("Connection Error").font(.headline)
                            Text(error).foregroundStyle(.secondary)
                            Button("Retry") { Task { await loadData() } }
                                .buttonStyle(.bordered)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 50)
                    } else {
                        // 1. Schools Section
                        SectionHeader(title: "Top Schools", subtitle: "Certified institutions")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 16) {
                                ForEach(schools) { school in
                                    ProviderCard(provider: school, userId: currentUserId)
                                }
                            }
                            .padding(.horizontal)
                        }

                        // 2. Tutors Section
                        SectionHeader(title: "Featured Tutors", subtitle: "Personalized 1-on-1 learning")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 16) {
                                ForEach(tutors) { tutor in
                                    ProviderCard(provider: tutor, userId: currentUserId)
                                }
                            }
                            .padding(.horizontal)
                        }

                        // 3. All Courses
                        SectionHeader(title: "Available Courses", subtitle: "Explore by subject")
                        VStack(spacing: 12) {
                            ForEach(courses) { course in
                                CourseRow(course: course, userId: currentUserId)
                                    .padding(.horizontal)
                                    .padding(.vertical, 8)
                                    .background(Color(UIColor.secondarySystemGroupedBackground))
                                    .cornerRadius(12)
                                    .padding(.horizontal)
                            }
                        }
                    }
                }
                .padding(.vertical)
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("Marketplace")
            .toolbar {
                Button(action: { Task { await loadData() } }) {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .onAppear {
            Task { await loadData() }
        }
    }
    
    func loadData() async {
        isLoading = true
        errorMessage = nil
        do {
            async let fetchedCourses = BackendService.shared.fetchCourses()
            async let fetchedTutors = BackendService.shared.fetchProviders(type: "tutor")
            async let fetchedSchools = BackendService.shared.fetchProviders(type: "school")
            
            self.courses = try await fetchedCourses
            self.tutors = try await fetchedTutors
            self.schools = try await fetchedSchools
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

struct SectionHeader: View {
    let title: String
    let subtitle: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.title2).bold()
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
    }
}

struct ProviderCard: View {
    let provider: Provider
    let userId: Int
    
    var body: some View {
        NavigationLink(destination: ProviderDetailView(providerId: provider.id, currentUserId: userId)) {
            VStack(alignment: .leading) {
                ZStack(alignment: .topTrailing) {
                    Rectangle()
                        .fill(Color.blue.opacity(0.1))
                        .frame(width: 160, height: 100)
                    
                    HStack(spacing: 2) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 10))
                        Text(String(format: "%.1f", provider.rating))
                            .font(.system(size: 12, weight: .bold))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .padding(8)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(provider.name ?? "Teacher")
                        .font(.headline)
                        .lineLimit(1)
                    
                    Text(provider.bio_short)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .frame(height: 32)
                }
                .padding(12)
            }
            .frame(width: 160)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }
}

struct CourseRow: View {
    let course: Course
    let userId: Int
    @State private var isEnrolled = false
    @State private var isEnrolling = false
    
    var body: some View {
        HStack {
            // Clickable area for details
            NavigationLink(destination: ProviderDetailView(providerId: course.provider_id, currentUserId: userId)) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(course.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(course.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                    
                    HStack {
                        Badge(text: course.mode.capitalized, color: course.mode == "online" ? .blue : .orange)
                    }
                }
            }
            
            Spacer()
            
            // Enrollment Button (Independent)
            Button {
                enroll()
            } label: {
                if isEnrolling {
                    ProgressView()
                } else {
                    Text(isEnrolled ? "Joined" : "Enroll")
                        .fontWeight(.semibold)
                        .font(.caption)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(isEnrolled ? Color.green.opacity(0.2) : Color.accentColor)
                        .foregroundStyle(isEnrolled ? .green : .white)
                        .clipShape(Capsule())
                }
            }
            .disabled(isEnrolled || isEnrolling)
            .buttonStyle(.plain) // Important to not trigger row selection
        }
        .padding(.vertical, 4)
    }
    
    func enroll() {
        isEnrolling = true
        Task {
            do {
                _ = try await BackendService.shared.enroll(studentId: userId, courseId: course.id)
                withAnimation { isEnrolled = true }
            } catch {
                print("Enrollment failed: \(error)")
            }
            isEnrolling = false
        }
    }
}

struct Badge: View {
    let text: String
    let color: Color
    
    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .bold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.1))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}

#Preview {
    MarketplaceView(currentUserId: 1)
}
