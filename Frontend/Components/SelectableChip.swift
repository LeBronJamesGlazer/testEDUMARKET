//
//  SelectableChip.swift
//  edum_front
//
//  Reusable chip components
//

import SwiftUI

/// Toggleable chip for multi-select options
struct SelectableChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? Color.blue : Color(.systemGray6))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(20)
        }
        .buttonStyle(.plain)
    }
}

/// Feedback options for course reviews
struct FeedbackOptions {
    static let likeOptions = [
        "Clear explanations",
        "Engaging content",
        "Good examples",
        "Helpful exercises",
        "Well organized",
        "Expert instructor"
    ]
    
    static let improveOptions = [
        "More examples",
        "Better pacing",
        "More exercises",
        "Clearer audio",
        "Updated content",
        "More interaction"
    ]
}

#Preview {
    VStack(spacing: 20) {
        HStack {
            SelectableChip(title: "Selected", isSelected: true) {}
            SelectableChip(title: "Not Selected", isSelected: false) {}
        }
    }
    .padding()
}
