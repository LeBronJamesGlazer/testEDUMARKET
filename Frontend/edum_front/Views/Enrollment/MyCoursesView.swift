//
//  MyCoursesView.swift
//  edum_front
//
//  User's enrolled courses view
//

import SwiftUI

struct MyCoursesView: View {
    @EnvironmentObject var enrollmentManager: EnrollmentManager
    @State private var selectedTab: EnrollmentTab = .active
    
    var body: some View {
        VStack(spacing: 0) {
            // Tab selector
            Picker("Status", selection: $selectedTab) {
                Text("Active").tag(EnrollmentTab.active)
                Text("Completed").tag(EnrollmentTab.completed)
            }
            .pickerStyle(.segmented)
            .padding()
            
            // Content
            if enrollmentManager.loadingState.isLoading {
                Spacer()
                ProgressView()
                Spacer()
            } else if displayedEnrollments.isEmpty {
                EmptyEnrollmentsView(tab: selectedTab)
            } else {
                List {
                    ForEach(displayedEnrollments) { enrollment in
                        NavigationLink {
                            FullCourseView(courseId: enrollment.course.id)
                        } label: {
                            EnrollmentRow(enrollment: enrollment)
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("My Courses")
        .refreshable {
            await enrollmentManager.loadEnrollments()
        }
        .task {
            await enrollmentManager.loadEnrollments()
        }
    }
    
    private var displayedEnrollments: [Enrollment] {
        switch selectedTab {
        case .active: return enrollmentManager.activeEnrollments
        case .completed: return enrollmentManager.completedEnrollments
        }
    }
}

// MARK: - Enrollment Tab
enum EnrollmentTab {
    case active, completed
}

// MARK: - Enrollment Row
struct EnrollmentRow: View {
    let enrollment: Enrollment
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(enrollment.course.title)
                    .font(.headline)
                
                Spacer()
                
                // Mode badge
                Text(enrollment.course.mode.capitalized)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(enrollment.course.mode.lowercased() == "online" ? Color.blue.opacity(0.2) : Color.green.opacity(0.2))
                    .foregroundColor(enrollment.course.mode.lowercased() == "online" ? .blue : .green)
                    .cornerRadius(4)
            }
            
            HStack {
                // Status
                HStack(spacing: 4) {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 8, height: 8)
                    Text(enrollment.status.capitalized)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Enrolled date
                Text("Enrolled: \(enrollment.formattedEnrollDate)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 8)
    }
    
    private var statusColor: Color {
        switch enrollment.enrollmentStatus {
        case .active: return .green
        case .completed: return .blue
        case .cancelled: return .gray
        }
    }
}

// MARK: - Empty Enrollments View
struct EmptyEnrollmentsView: View {
    let tab: EnrollmentTab
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "book.closed")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text(tab == .active
                 ? "You haven't enrolled in any courses yet."
                 : "No completed courses yet.")
                .font(.headline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            if tab == .active {
                NavigationLink("Browse Courses") {
                    HomeView()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
