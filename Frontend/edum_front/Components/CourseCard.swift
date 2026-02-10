//
//  CourseCard.swift
//  edum_front
//
//  Reusable course card component
//

import SwiftUI

/// Reusable course card component for Course type
struct CourseCard: View {
    let course: Course
    let showRating: Bool
    let rating: Double
    
    init(course: Course, showRating: Bool = true, rating: Double = 4.5) {
        self.course = course
        self.showRating = showRating
        self.rating = rating
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header with mode badge
            HStack {
                Text(course.title)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                
                Spacer()
                
                ModeBadge(mode: course.courseMode)
            }
            
            Text(course.description ?? "No description available")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineLimit(2)
            
            // Footer with subject and rating
            HStack {
                if let subject = course.subject {
                    Label(subject.name, systemImage: "book.closed")
                        .font(.caption)
                        .foregroundColor(.blue)
                } else {
                    Label("No subject", systemImage: "book.closed")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                
                Spacer()
                
                if showRating {
                    StarRatingDisplay(rating: rating, starSize: 10)
                }
            }
            
            // Category
            if let subject = course.subject, let category = subject.category {
                HStack {
                    Image(systemName: "folder")
                        .font(.caption2)
                    Text(category)
                        .font(.caption)
                }
                .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

/// Mode badge component for displaying course mode
struct ModeBadge: View {
    let mode: CourseMode
    
    var body: some View {
        Text(mode.displayName)
            .font(.caption)
            .fontWeight(.medium)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(mode == .online ? Color.blue.opacity(0.2) : Color.green.opacity(0.2))
            .foregroundColor(mode == .online ? .blue : .green)
            .cornerRadius(6)
    }
}
