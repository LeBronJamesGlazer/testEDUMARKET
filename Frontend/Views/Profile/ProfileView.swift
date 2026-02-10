////
////  ProfileView.swift
////  edum_front
////
////  User profile view
////
//
//import SwiftUI
//import Combine
//
//struct ProfileView: View {
//    @EnvironmentObject var authManager: AuthManager
//    @StateObject private var viewModel = ProfileViewModel()
//    
//    var body: some View {
//        Group {
//            if case .authenticated(let user) = authManager.authState {
//                List {
//                    // User Info Section
//                    Section {
//                        // Avatar and name
//                        HStack(spacing: 16) {
//                            Image(systemName: "person.circle.fill")
//                                .font(.system(size: 60))
//                                .foregroundColor(.blue)
//                            
//                            VStack(alignment: .leading, spacing: 4) {
//                                Text(user.fullName)
//                                    .font(.headline)
//                                Text(user.email)
//                                    .font(.subheadline)
//                                    .foregroundColor(.secondary)
//                                
//                                // Role badge
//                                Text(user.userRole.displayName)
//                                    .font(.caption)
//                                    .padding(.horizontal, 8)
//                                    .padding(.vertical, 4)
//                                    .background(Color.blue.opacity(0.2))
//                                    .foregroundColor(.blue)
//                                    .cornerRadius(4)
//                            }
//                        }
//                        .padding(.vertical, 8)
//                    }
//                    
//                    // Profile Details
//                    Section("Profile Details") {
//                        ProfileRow(label: "Full Name", value: user.fullName) {
//                            viewModel.isEditingName = true
//                        }
//                        
//                        ProfileRow(label: "Birth Date", value: formattedBirthDate(user.birthDate)) {
//                            viewModel.isEditingBirthDate = true
//                        }
//                        
//                        ProfileRow(label: "Grade", value: user.grade ?? "Not set") {
//                            viewModel.isEditingGrade = true
//                        }
//                        
//                        HStack {
//                            Text("Email")
//                            .foregroundColor(.secondary)
//                            Spacer()
//                            Text(user.email)
//                        }
//                    }
//                    
//                    // Subscription Section
//                    Section("Subscription") {
//                        SubscriptionStatusView()
//                    }
//                    
//                    // Logout
//                    Section {
//                        Button(role: .destructive) {
//                            authManager.logout()
//                        } label: {
//                            HStack {
//                                Image(systemName: "rectangle.portrait.and.arrow.right")
//                                Text("Log Out")
//                            }
//                        }
//                    }
//                }
//                .navigationTitle("Profile")
//                .sheet(isPresented: $viewModel.isEditingName) {
//                    if case .authenticated(let user) = authManager.authState {
//                        EditFieldSheet(
//                            title: "Edit Name",
//                            value: user.fullName,
//                            placeholder: "Full Name"
//                        ) { newValue in
//                            await viewModel.updateName(newValue)
//                        }
//                    }
//                }
//                .sheet(isPresented: $viewModel.isEditingBirthDate) {
//                    if case .authenticated(let user) = authManager.authState {
//                        EditDateSheet(
//                            title: "Edit Birth Date",
//                            value: parseBirthDate(user.birthDate)
//                        ) { newValue in
//                            await viewModel.updateBirthDate(newValue)
//                        }
//                    }
//                }
//                .sheet(isPresented: $viewModel.isEditingGrade) {
//                    if case .authenticated(let user) = authManager.authState {
//                        EditFieldSheet(
//                            title: "Edit Grade",
//                            value: user.grade ?? "",
//                            placeholder: "Grade (e.g., 10th)"
//                        ) { newValue in
//                            await viewModel.updateGrade(newValue)
//                        }
//                    }
//                }
//
//                // Instructor Mode
//                Section {
//                    Button {
//                        viewModel.isShowingProviderDashboard = true
//                    } label: {
//                        HStack {
//                            Image(systemName: "list.bullet.clipboard")
//                            Text(user.isProvider ? "Provider Dashboard" : "Become an Instructor")
//                        }
//                    }
//                }
//            } else {
//                // Fallback if somehow accessed while not authenticated (shouldn't happen due to RootView)
//                ProgressView()
//            }
//        }
//        .fullScreenCover(isPresented: $viewModel.isShowingProviderDashboard) {
//            ProviderDashboardView()
//                .overlay(alignment: .topLeading) {
//                    Button("Close") { viewModel.isShowingProviderDashboard = false }
//                        .padding()
//                }
//        }
//    }
//    
//    private func formattedBirthDate(_ dateString: String?) -> String {
//        guard let dateString = dateString else { return "Not set" }
//        
//        // Parse YYYY-MM-DD format
//        let inputFormatter = DateFormatter()
//        inputFormatter.dateFormat = "yyyy-MM-dd"
//        
//        guard let date = inputFormatter.date(from: dateString) else {
//            return dateString // Return as-is if parsing fails
//        }
//        
//        let outputFormatter = DateFormatter()
//        outputFormatter.dateStyle = .medium
//        return outputFormatter.string(from: date)
//    }
//    
//    private func parseBirthDate(_ dateString: String?) -> Date? {
//        // Safe check for date format
//        guard let dateString = dateString else { return nil }
//        
//        // First try standard ISO8601 decoder logic if needed, but the model likely stores a string
//        // Assuming backend sends YYYY-MM-DD string as per previous code context
//        let formatter = DateFormatter()
//        formatter.dateFormat = "yyyy-MM-dd"
//        return formatter.date(from: dateString)
//    }
//}
//
//// MARK: - Profile Row
//struct ProfileRow: View {
//    let label: String
//    let value: String
//    let onEdit: () -> Void
//    
//    var body: some View {
//        HStack {
//            Text(label)
//                .foregroundColor(.secondary)
//            Spacer()
//            Text(value)
//            Button(action: onEdit) {
//                Image(systemName: "pencil")
//                    .foregroundColor(.blue)
//            }
//        }
//    }
//}
//
//// MARK: - Subscription Status View
//struct SubscriptionStatusView: View {
//    @EnvironmentObject var appState: AppState
//    @State private var showSubscriptionPlans = false
//    
//    private var subscription: Subscription? {
//        AppState.shared.subscription
//    }
//    
//    var body: some View {
//        VStack(spacing: 12) {
//            if let sub = subscription {
//                VStack(alignment: .leading, spacing: 8) {
//                    HStack {
//                        Text(sub.tier)
//                            .font(.headline)
//                        
//                        Spacer()
//                        
//                        if sub.isActive && !sub.hasExpired {
//                            Text("Active")
//                                .font(.caption)
//                                .padding(.horizontal, 8)
//                                .padding(.vertical, 4)
//                                .background(Color.green.opacity(0.2))
//                                .foregroundColor(.green)
//                                .cornerRadius(4)
//                        } else {
//                            Text("Expired")
//                                .font(.caption)
//                                .padding(.horizontal, 8)
//                                .padding(.vertical, 4)
//                                .background(Color.red.opacity(0.2))
//                                .foregroundColor(.red)
//                                .cornerRadius(4)
//                        }
//                    }
//                    
//                    Text("Expires: \(sub.formattedExpiryDate)")
//                        .font(.subheadline)
//                        .foregroundColor(.secondary)
//                    
//                    if sub.isExpiringSoon {
//                        HStack {
//                            Image(systemName: "exclamationmark.triangle.fill")
//                                .foregroundColor(.orange)
//                            Text("Expiring in \(sub.daysUntilExpiry) days")
//                                .font(.caption)
//                                .foregroundColor(.orange)
//                        }
//                    }
//                }
//                
//                // Extend/Renew button
//                if sub.hasExpired || sub.isExpiringSoon {
//                    Button {
//                        showSubscriptionPlans = true
//                    } label: {
//                        HStack {
//                            Image(systemName: "arrow.clockwise")
//                            Text(sub.hasExpired ? "Renew Subscription" : "Extend Subscription")
//                        }
//                        .frame(maxWidth: .infinity)
//                    }
//                    .buttonStyle(.borderedProminent)
//                }
//            } else {
//                VStack(spacing: 12) {
//                    Image(systemName: "crown.fill")
//                    .font(.title)
//                    .foregroundColor(.yellow)
//                    Text("No active subscription")
//                        .font(.subheadline)
//                        .foregroundColor(.secondary)
//                    Text("Subscribe to enroll in courses")
//                        .font(.caption)
//                        .foregroundColor(.secondary)
//                    
//                    Button {
//                        showSubscriptionPlans = true
//                    } label: {
//                        HStack {
//                            Image(systemName: "creditcard.fill")
//                            Text("Buy Subscription")
//                        }
//                        .frame(maxWidth: .infinity)
//                    }
//                    .buttonStyle(.borderedProminent)
//                }
//                .frame(maxWidth: .infinity)
//                .padding(.vertical)
//            }
//        }
//        .sheet(isPresented: $showSubscriptionPlans) {
//            SubscriptionPlansView()
//        }
//    }
//}
//
//
//// MARK: - Edit Sheets
//struct EditFieldSheet: View {
//    let title: String
//    @State var value: String
//    let placeholder: String
//    let onSave: (String) async -> Void
//    
//    @Environment(\.dismiss) private var dismiss
//    @State private var isSaving = false
//    
//    var body: some View {
//        NavigationStack {
//            Form {
//                TextField(placeholder, text: $value)
//            }
//            .navigationTitle(title)
//            .navigationBarTitleDisplayMode(.inline)
//            .toolbar {
//                ToolbarItem(placement: .cancellationAction) {
//                    Button("Cancel") { dismiss() }
//                }
//                ToolbarItem(placement: .confirmationAction) {
//                    Button("Save") {
//                        Task {
//                            isSaving = true
//                            await onSave(value)
//                            dismiss()
//                        }
//                    }
//                    .disabled(value.isEmpty || isSaving)
//                }
//            }
//        }
//        .presentationDetents([.medium])
//    }
//}
//
//struct EditDateSheet: View {
//    let title: String
//    @State var value: Date
//    let onSave: (Date?) async -> Void
//    
//    @Environment(\.dismiss) private var dismiss
//    @State private var isSaving = false
//    
//    init(title: String, value: Date?, onSave: @escaping (Date?) async -> Void) {
//        self.title = title
//        self._value = State(initialValue: value ?? Date())
//        self.onSave = onSave
//    }
//    
//    var body: some View {
//        NavigationStack {
//            Form {
//                DatePicker("Birth Date", selection: $value, displayedComponents: .date)
//                    .datePickerStyle(.graphical)
//            }
//            .navigationTitle(title)
//            .navigationBarTitleDisplayMode(.inline)
//            .toolbar {
//                ToolbarItem(placement: .cancellationAction) {
//                    Button("Cancel") { dismiss() }
//                }
//                ToolbarItem(placement: .confirmationAction) {
//                    Button("Save") {
//                        Task {
//                            isSaving = true
//                            await onSave(value)
//                            dismiss()
//                        }
//                    }
//                    .disabled(isSaving)
//                }
//            }
//        }
//        .presentationDetents([.large])
//    }
//}
//
//// MARK: - Profile ViewModel
//@MainActor
//class ProfileViewModel: ObservableObject {
//    @Published var isEditingName = false
//    @Published var isEditingBirthDate = false
//    @Published var isEditingGrade = false
//    @Published var isShowingProviderDashboard = false
//    @Published var loadingState: LoadingState = .idle
//    
//    private let userService = UserService()
//    
//    func updateName(_ name: String) async {
//        guard let userId = TokenManager.shared.userId else { return }
//        
//        do {
//            let updatedUser = try await userService.updateUser(id: userId, fullName: name)
//            AppState.shared.setUser(updatedUser)
//        } catch {
//            // Handle error
//        }
//    }
//    
//    func updateBirthDate(_ date: Date?) async {
//        guard let userId = TokenManager.shared.userId else { return }
//        
//        do {
//            let updatedUser = try await userService.updateUser(id: userId, birthDate: date)
//            AppState.shared.setUser(updatedUser)
//        } catch {
//            // Handle error
//        }
//    }
//    
//    func updateGrade(_ grade: String) async {
//        guard let userId = TokenManager.shared.userId else { return }
//        
//        do {
//            let updatedUser = try await userService.updateUser(id: userId, grade: grade.isEmpty ? nil : grade)
//            AppState.shared.setUser(updatedUser)
//        } catch {
//            // Handle error
//        }
//    }
//}

//
//  ProfileView.swift
//  edum_front
//
//  User profile view
//

import SwiftUI
import Combine

struct ProfileView: View {
    @EnvironmentObject var authManager: AuthManager
    @StateObject private var viewModel = ProfileViewModel()
    @State private var birthDateForEditing: Date? = nil
    
    var body: some View {
        Group {
            if case .authenticated(let user) = authManager.authState {
                List {
                    // User Info Section
                    Section {
                        // Avatar and name
                        HStack(spacing: 16) {
                            Image(systemName: "person.circle.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.blue)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(user.fullName)
                                    .font(.headline)
                                Text(user.email)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                
                                // Role badge
                                Text(user.userRole.displayName)
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.blue.opacity(0.2))
                                    .foregroundColor(.blue)
                                    .cornerRadius(4)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                    
                    // Profile Details
                    Section("Profile Details") {
                        ProfileRow(label: "Full Name", value: user.fullName) {
                            viewModel.isEditingName = true
                        }
                        
                        ProfileRow(label: "Birth Date", value: formattedBirthDate(user.birthDate)) {
                            // Capture the parsed date BEFORE opening the sheet
                            // This isolates the sheet from authState re-evaluations
                            birthDateForEditing = parseBirthDate(user.birthDate)
                            viewModel.isEditingBirthDate = true
                        }
                        
                        ProfileRow(label: "Grade", value: user.grade ?? "Not set") {
                            viewModel.isEditingGrade = true
                        }
                        
                        HStack {
                            Text("Email")
                            .foregroundColor(.secondary)
                            Spacer()
                            Text(user.email)
                        }
                    }
                    
                    // Subscription Section
                    Section("Subscription") {
                        SubscriptionStatusView()
                    }
                    
                    // Security Section
                    Section("Security") {
                        Button {
                            viewModel.isChangingPassword = true
                        } label: {
                            HStack {
                                Image(systemName: "lock.fill")
                                Text("Change Password")
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.secondary)
                            }
                            .foregroundColor(.primary)
                        }
                    }
                    
                    // Actions Section
                    Section {
                        // Provider/Instructor button
                        Button {
                            viewModel.isShowingProviderDashboard = true
                        } label: {
                            HStack {
                                Image(systemName: "list.bullet.clipboard")
                                Text(user.isProvider ? "Provider Dashboard" : "Become an Instructor")
                            }
                            .foregroundColor(.primary)
                        }
                        
                        // Logout button
                        Button(role: .destructive) {
                            authManager.logout()
                        } label: {
                            HStack {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                Text("Log Out")
                            }
                        }
                    }
                }
                .navigationTitle("Profile")
                .sheet(isPresented: $viewModel.isEditingName) {
                    if case .authenticated(let user) = authManager.authState {
                        EditFieldSheet(
                            title: "Edit Name",
                            value: user.fullName,
                            placeholder: "Full Name"
                        ) { newValue in
                            await viewModel.updateName(newValue)
                        }
                    }
                }
                .sheet(isPresented: $viewModel.isEditingBirthDate) {
                    // Use the pre-captured birthDateForEditing — NOT parseBirthDate(user.birthDate)
                    // This prevents authState changes from re-creating the sheet with a different value
                    EditDateSheet(
                        title: "Edit Birth Date",
                        value: birthDateForEditing
                    ) { newValue in
                        print("🛠️ [ProfileView] Closure called with: \(String(describing: newValue))")
                        await viewModel.updateBirthDate(newValue)
                    }
                }
                .sheet(isPresented: $viewModel.isEditingGrade) {
                    if case .authenticated(let user) = authManager.authState {
                        EditFieldSheet(
                            title: "Edit Grade",
                            value: user.grade ?? "",
                            placeholder: "Grade (e.g., 10th)"
                        ) { newValue in
                            await viewModel.updateGrade(newValue)
                        }
                    }
                }
                .sheet(isPresented: $viewModel.isChangingPassword) {
                    ChangePasswordSheet { old, new in
                        try await viewModel.changePassword(oldPassword: old, newPassword: new)
                    }
                }
                .fullScreenCover(isPresented: $viewModel.isShowingProviderDashboard) {
                    ProviderDashboardView()
                }
            } else {
                // Fallback if somehow accessed while not authenticated (shouldn't happen due to RootView)
                ProgressView()
            }
        }
    }
    
    private func formattedBirthDate(_ dateString: String?) -> String {
        guard let dateString = dateString else { return "Not set" }
        
        let inputFormatter = DateFormatter()
        inputFormatter.dateFormat = "yyyy-MM-dd"
        inputFormatter.timeZone = TimeZone(identifier: "UTC")
        inputFormatter.locale = Locale(identifier: "en_US_POSIX")
        
        guard let date = inputFormatter.date(from: dateString) else {
            return dateString
        }
        
        let outputFormatter = DateFormatter()
        outputFormatter.dateStyle = .medium
        outputFormatter.timeZone = TimeZone(identifier: "UTC")
        return outputFormatter.string(from: date)
    }
    
    private func parseBirthDate(_ dateString: String?) -> Date? {
        guard let dateString = dateString else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.date(from: dateString)
    }
}

// MARK: - Profile Row
struct ProfileRow: View {
    let label: String
    let value: String
    let onEdit: () -> Void
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
            Button(action: onEdit) {
                Image(systemName: "pencil")
                    .foregroundColor(.blue)
            }
        }
    }
}

// MARK: - Subscription Status View
struct SubscriptionStatusView: View {
    @EnvironmentObject var appState: AppState
    @State private var showSubscriptionPlans = false
    
    private var subscription: Subscription? {
        AppState.shared.subscription
    }
    
    var body: some View {
        VStack(spacing: 12) {
            if let sub = subscription {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(sub.tier)
                            .font(.headline)
                        
                        Spacer()
                        
                        if sub.isActive && !sub.hasExpired {
                            Text("Active")
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.green.opacity(0.2))
                                .foregroundColor(.green)
                                .cornerRadius(4)
                        } else {
                            Text("Expired")
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.red.opacity(0.2))
                                .foregroundColor(.red)
                                .cornerRadius(4)
                        }
                    }
                    
                    Text("Expires: \(sub.formattedExpiryDate)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    if sub.isExpiringSoon {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("Expiring in \(sub.daysUntilExpiry) days")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                    }
                }
                
                // Extend/Renew button
                if sub.hasExpired || sub.isExpiringSoon {
                    Button {
                        showSubscriptionPlans = true
                    } label: {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                            Text(sub.hasExpired ? "Renew Subscription" : "Extend Subscription")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "crown.fill")
                    .font(.title)
                    .foregroundColor(.yellow)
                    Text("No active subscription")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Text("Subscribe to enroll in courses")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button {
                        showSubscriptionPlans = true
                    } label: {
                        HStack {
                            Image(systemName: "creditcard.fill")
                            Text("Buy Subscription")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical)
            }
        }
        .sheet(isPresented: $showSubscriptionPlans) {
            SubscriptionPlansView()
        }
    }
}


// MARK: - Edit Sheets
struct EditFieldSheet: View {
    let title: String
    @State var value: String
    let placeholder: String
    let onSave: (String) async -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var isSaving = false
    
    var body: some View {
        NavigationStack {
            Form {
                TextField(placeholder, text: $value)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            isSaving = true
                            await onSave(value)
                            dismiss()
                        }
                    }
                    .disabled(value.isEmpty || isSaving)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

struct EditDateSheet: View {
    let title: String
    let onSave: (Date?) async -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var value: Date
    @State private var isSaving = false
    
    init(title: String, value: Date?, onSave: @escaping (Date?) async -> Void) {
        self.title = title
        self.onSave = onSave
        // Initialize state directly in init — avoids .onAppear reset bug
        _value = State(initialValue: value ?? Date())
        print("🛠️ [EditDateSheet] init with date: \(value ?? Date())")
    }
    
    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Birth Date", selection: $value, displayedComponents: .date)
                    .datePickerStyle(.graphical)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        // Capture value to local let BEFORE async boundary
                        let dateToSend = value
                        print("🛠️ [EditDateSheet] Save tapped, dateToSend: \(dateToSend)")
                        Task {
                            isSaving = true
                            await onSave(dateToSend)
                            dismiss()
                        }
                    }
                    .disabled(isSaving)
                }
            }
        }
        .presentationDetents([.large])
    }
}

// MARK: - Profile ViewModel
@MainActor
class ProfileViewModel: ObservableObject {
    @Published var isEditingName = false
    @Published var isEditingBirthDate = false
    @Published var isEditingGrade = false
    @Published var isChangingPassword = false
    @Published var isShowingProviderDashboard = false
    @Published var loadingState: LoadingState = .idle
    
    private let userService = UserService()
    
    func updateName(_ name: String) async {
        guard let userId = TokenManager.shared.userId else { return }
        
        do {
            let updatedUser = try await userService.updateUser(id: userId, fullName: name)
            AppState.shared.setUser(updatedUser)
        } catch {
            // Handle error
        }
    }
    
    func updateBirthDate(_ date: Date?) async {
        print("🛠️ [ProfileViewModel] Receiving date: \(String(describing: date))")
        guard let userId = TokenManager.shared.userId else { return }
        
        do {
            let updatedUser = try await userService.updateUser(id: userId, birthDate: date)
            AppState.shared.setUser(updatedUser)
        } catch {
            // Handle error
        }
    }
    
    func updateGrade(_ grade: String) async {
        guard let userId = TokenManager.shared.userId else { return }
        
        do {
            let updatedUser = try await userService.updateUser(id: userId, grade: grade.isEmpty ? nil : grade)
            AppState.shared.setUser(updatedUser)
        } catch {
            // Handle error
        }
    }
    
    func changePassword(oldPassword: String, newPassword: String) async throws {
        guard let userId = TokenManager.shared.userId else {
            throw NetworkError.unauthorized
        }
        
        _ = try await userService.changePassword(
            userId: userId,
            oldPassword: oldPassword,
            newPassword: newPassword
        )
    }
}
