import SwiftUI

struct MyLearningView: View {
    let userId: Int
    @State private var myCourses: [StudentCourse] = []
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            Group {
                if isLoading {
                    ProgressView("Loading your courses...")
                } else if myCourses.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "books.vertical")
                            .font(.system(size: 50))
                            .foregroundStyle(.secondary)
                        Text("No active courses")
                            .font(.headline)
                        Text("Explore the marketplace to enroll in new classes.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    List {
                        ForEach(myCourses) { item in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.course.title)
                                        .font(.headline)
                                    Text(item.course.description)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                    
                                    Badge(text: item.course.mode.capitalized, color: .green)
                                }
                                Spacer()
                            }
                            .swipeActions {
                                Button(role: .destructive) {
                                    drop(enrollmentId: item.enrollment_id)
                                } label: {
                                    Label("Drop", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("My Learning")
            .onAppear {
                loadCourses()
            }
        }
    }
    
    func loadCourses() {
        isLoading = true
        Task {
            do {
                myCourses = try await BackendService.shared.fetchMyCourses(userId: userId)
            } catch {
                print("Failed to fetch my courses: \(error)")
            }
            isLoading = false
        }
    }
    
    func drop(enrollmentId: Int) {
        Task {
            do {
                try await BackendService.shared.dropCourse(enrollmentId: enrollmentId)
                withAnimation {
                    myCourses.removeAll { $0.enrollment_id == enrollmentId }
                }
            } catch {
                print("Failed to drop: \(error)")
            }
        }
    }
}
#Preview {
    MyLearningView(userId: 1)
}
