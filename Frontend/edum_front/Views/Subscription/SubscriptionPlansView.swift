//
//  SubscriptionPlansView.swift
//  edum_front
//
//  Subscription plans selection and purchase
//

import SwiftUI
import Combine

// MARK: - Subscription Plan
struct SubscriptionPlan: Identifiable {
    let id: Int
    let months: Int
    let pricePerMonth: Decimal
    let discountPercent: Int
    
    var totalPrice: Decimal {
        pricePerMonth * Decimal(months) * (1 - Decimal(discountPercent) / 100)
    }
    
    var formattedPricePerMonth: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter.string(from: pricePerMonth as NSDecimalNumber) ?? "$\(pricePerMonth)"
    }
    
    var formattedTotalPrice: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter.string(from: totalPrice as NSDecimalNumber) ?? "$\(totalPrice)"
    }
    
    var monthsLabel: String {
        months == 1 ? "1 Month" : "\(months) Months"
    }
    
    static let allPlans: [SubscriptionPlan] = [
        SubscriptionPlan(id: 1, months: 1, pricePerMonth: 9.99, discountPercent: 0),
        SubscriptionPlan(id: 2, months: 2, pricePerMonth: 9.99, discountPercent: 5),
        SubscriptionPlan(id: 3, months: 3, pricePerMonth: 9.99, discountPercent: 10),
        SubscriptionPlan(id: 6, months: 6, pricePerMonth: 9.99, discountPercent: 20),
        SubscriptionPlan(id: 12, months: 12, pricePerMonth: 9.99, discountPercent: 30)
    ]
}

// MARK: - Subscription Plans View
struct SubscriptionPlansView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = SubscriptionPlansViewModel()
    @State private var selectedPlan: SubscriptionPlan?
    @State private var showConfirmation = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 8) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.yellow)
                        
                        Text("Unlock Full Access")
                            .font(.title)
                            .fontWeight(.bold)
                        
                        Text("Subscribe to enroll in courses, access all content, and leave reviews.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .padding(.top)
                    
                    // Plans
                    VStack(spacing: 12) {
                        ForEach(SubscriptionPlan.allPlans) { plan in
                            SubscriptionPlanCard(
                                plan: plan,
                                isSelected: selectedPlan?.id == plan.id,
                                onSelect: { selectedPlan = plan }
                            )
                        }
                    }
                    .padding(.horizontal)
                    
                    // Features
                    VStack(alignment: .leading, spacing: 12) {
                        Text("What's included:")
                            .font(.headline)
                        
                        FeatureRow(icon: "book.fill", text: "Unlimited course enrollments")
                        FeatureRow(icon: "play.circle.fill", text: "Full access to all lessons")
                        FeatureRow(icon: "star.fill", text: "Write reviews for courses")
                        FeatureRow(icon: "doc.text.fill", text: "Access assessments and quizzes")
                        FeatureRow(icon: "calendar", text: "View course schedules")
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    .padding(.horizontal)
                    
                    // Subscribe button
                    Button {
                        showConfirmation = true
                    } label: {
                        HStack {
                            if viewModel.isLoading {
                                ProgressView()
                                    .tint(.white)
                            }
                            Text(selectedPlan != nil ? "Subscribe for \(selectedPlan!.formattedTotalPrice)" : "Select a plan")
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(selectedPlan != nil ? Color.blue : Color.gray)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    .disabled(selectedPlan == nil || viewModel.isLoading)
                    .padding(.horizontal)
                    
                    // Disclaimer
                    Text("This is a demo. No real payment will be processed.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.bottom)
                }
            }
            .navigationTitle("Subscription Plans")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert("Confirm Purchase", isPresented: $showConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Subscribe") {
                    if let plan = selectedPlan {
                        Task {
                            await viewModel.subscribe(plan: plan)
                            if viewModel.success {
                                dismiss()
                            }
                        }
                    }
                }
            } message: {
                if let plan = selectedPlan {
                    Text("Subscribe to the \(plan.monthsLabel) plan for \(plan.formattedTotalPrice)?")
                }
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK") {}
            } message: {
                Text(viewModel.errorMessage)
            }
        }
    }
}

// MARK: - Subscription Plan Card
struct SubscriptionPlanCard: View {
    let plan: SubscriptionPlan
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(plan.monthsLabel)
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        if plan.discountPercent > 0 {
                            Text("-\(plan.discountPercent)%")
                                .font(.caption)
                                .fontWeight(.bold)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.green)
                                .foregroundColor(.white)
                                .cornerRadius(4)
                        }
                    }
                    
                    if plan.months > 1 {
                        Text("\(plan.formattedPricePerMonth)/month")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                Text(plan.formattedTotalPrice)
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundColor(isSelected ? .blue : .secondary)
            }
            .padding()
            .background(isSelected ? Color.blue.opacity(0.1) : Color(.systemGray6))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
            )
            .cornerRadius(12)
        }
    }
}

// MARK: - Feature Row
struct FeatureRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 24)
            Text(text)
                .font(.subheadline)
        }
    }
}

// MARK: - Subscription Plans ViewModel
@MainActor
class SubscriptionPlansViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var success = false
    @Published var showError = false
    @Published var errorMessage = ""
    
    private let subscriptionService = SubscriptionService()
    
    func subscribe(plan: SubscriptionPlan) async {
        isLoading = true
        success = false
        
        do {
            let subscription = try await subscriptionService.createSubscription(
                tier: .premium,
                durationMonths: plan.months
            )
            
            // Update app state
            AppState.shared.updateSubscription(subscription)
            success = true
            
            // Log success
            print("[Subscription] Created: \(plan.months) months")
        } catch {
            errorMessage = "Failed to create subscription. Please try again."
            showError = true
            print("[Subscription] Error: \(error.localizedDescription)")
        }
        
        isLoading = false
    }
}
