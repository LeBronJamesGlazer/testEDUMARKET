import SwiftUI

struct ReviewSheet: View {
    let providerId: Int
    let userId: Int
    let onReviewSubmitted: () -> Void
    @Environment(\.dismiss) var dismiss
    
    @State private var rating: Int = 5
    @State private var comment: String = ""
    @State private var isSubmitting = false
    
    var body: some View {
        NavigationView {
            Form {
                Section("Rating") {
                    HStack {
                        ForEach(1...5, id: \.self) { star in
                            Image(systemName: star <= rating ? "star.fill" : "star")
                                .foregroundStyle(.yellow)
                                .onTapGesture {
                                    rating = star
                                }
                        }
                    }
                }
                
                Section("Comment") {
                    TextEditor(text: $comment)
                        .frame(height: 100)
                }
                
                Button {
                    submit()
                } label: {
                    if isSubmitting {
                        ProgressView()
                    } else {
                        Text("Submit Review")
                    }
                }
                .disabled(comment.isEmpty || isSubmitting)
            }
            .navigationTitle("Write a Review")
            .navigationBarItems(leading: Button("Cancel") { dismiss() })
        }
    }
    
    func submit() {
        isSubmitting = true
        Task {
            do {
                // In a real app, 'course_id' might be needed, but we link reviews to provider conceptually.
                // For now, we'll assume reviews are linked to the *first* course of the provider or provider directly.
                // Our Review model links to `course_id`. We need to fix this model mismatch.
                // Let's assume we link to course ID 0 or update the backend to support provider reviews.
                // For this prototype, we'll link to a dummy course ID (e.g. the first one found).
                
                // Workaround: We need a course ID to submit a review based on current Backend model.
                // Ideally, reviews should be on Provider.
                // Let's assume we review the "General Education" course (ID depends on DB).
                // I will fetch courses for this provider first.
                
                let courses = try await BackendService.shared.fetchCourses()
                if let firstCourse = courses.first(where: { $0.provider_id == providerId }) {
                    try await BackendService.shared.submitReview(courseId: firstCourse.id, studentId: userId, rating: rating, comment: comment)
                    onReviewSubmitted()
                    dismiss()
                } else {
                    print("No course found for provider")
                }
            } catch {
                print("Review failed: \(error)")
            }
            isSubmitting = false
        }
    }
}
#Preview {
    ReviewSheet(
        providerId: 1,
        userId: 1,
        onReviewSubmitted: {
            print("Mock submit")
        }
    )
}

