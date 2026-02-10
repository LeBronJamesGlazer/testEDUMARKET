//
//  StarRatingView.swift
//  edum_front
//
//  Created by Казбек Ахметов on 02.02.2026.
//

import SwiftUI

/// Interactive star rating component
struct StarRatingView: View {
    @Binding var rating: Int
    let maxRating: Int
    let starSize: CGFloat
    let spacing: CGFloat
    let activeColor: Color
    let inactiveColor: Color
    
    init(
        rating: Binding<Int>,
        maxRating: Int = 5,
        starSize: CGFloat = 28,
        spacing: CGFloat = 4,
        activeColor: Color = .yellow,
        inactiveColor: Color = .gray.opacity(0.3)
    ) {
        self._rating = rating
        self.maxRating = maxRating
        self.starSize = starSize
        self.spacing = spacing
        self.activeColor = activeColor
        self.inactiveColor = inactiveColor
    }
    
    var body: some View {
        HStack(spacing: spacing) {
            ForEach(1...maxRating, id: \.self) { index in
                Image(systemName: index <= rating ? "star.fill" : "star")
                    .font(.system(size: starSize))
                    .foregroundColor(index <= rating ? activeColor : inactiveColor)
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            rating = index
                        }
                    }
            }
        }
    }
}

/// Display-only star rating (non-interactive)
struct StarRatingDisplay: View {
    let rating: Double
    let maxRating: Int
    let starSize: CGFloat
    
    init(rating: Double, maxRating: Int = 5, starSize: CGFloat = 14) {
        self.rating = rating
        self.maxRating = maxRating
        self.starSize = starSize
    }
    
    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...maxRating, id: \.self) { index in
                Image(systemName: starIcon(for: index))
                    .font(.system(size: starSize))
                    .foregroundColor(.yellow)
            }
            
            Text(String(format: "%.1f", rating))
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    private func starIcon(for index: Int) -> String {
        let value = Double(index)
        if rating >= value {
            return "star.fill"
        } else if rating >= value - 0.5 {
            return "star.leadinghalf.filled"
        } else {
            return "star"
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        StarRatingView(rating: .constant(3))
        StarRatingDisplay(rating: 4.5)
    }
}
