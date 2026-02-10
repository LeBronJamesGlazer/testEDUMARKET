//
//  RegisterView.swift
//  edum_front
//
//  Registration screen
//

import SwiftUI

struct RegisterView: View {
    @EnvironmentObject var authManager: AuthManager
    @Environment(\.dismiss) private var dismiss
    
    @State private var fullName = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var birthDate = Calendar.current.date(byAdding: .year, value: -18, to: Date()) ?? Date()
    @State private var grade = ""
    @State private var passwordError: String?
    
    // Default date range: 1 year old to 120 years old
    private var dateRange: ClosedRange<Date> {
        let calendar = Calendar.current
        let now = Date()
        let minDate = calendar.date(byAdding: .year, value: -120, to: now) ?? now
        let maxDate = calendar.date(byAdding: .year, value: -1, to: now) ?? now
        return minDate...maxDate
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "person.crop.circle.badge.plus")
                        .font(.system(size: 60))
                        .foregroundColor(.blue)
                    
                    Text("Create Account")
                        .font(.title)
                        .fontWeight(.bold)
                }
                .padding(.top)
                
                // Form
                VStack(spacing: 16) {
                    // Full Name
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Full Name")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("Enter your full name", text: $fullName)
                            .textContentType(.name)
                            .textFieldStyle(.roundedBorder)
                    }
                    
                    // Email
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Email")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("Enter your email", text: $email)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                            .textFieldStyle(.roundedBorder)
                    }
                    
                    // Birth Date (Required)
                    HStack {
                        Text("Birth Date")
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        DatePicker(
                            "",
                            selection: $birthDate,
                            in: dateRange,
                            displayedComponents: .date
                        )
                        .datePickerStyle(.compact)
                        .labelsHidden()
                    }
                    .padding(.vertical, 4)
                    
                    // Grade (Optional)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Grade (Optional)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("e.g., 7, 10, or leave blank", text: $grade)
                            .textFieldStyle(.roundedBorder)
                    }
                    
                    // Password
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Password")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        SecureField("Enter password", text: $password)
                            .textContentType(.newPassword)
                            .textFieldStyle(.roundedBorder)
                            .onChange(of: password) { _, newValue in
                                validatePassword(newValue)
                            }
                        
                        if let error = passwordError {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                        
                        Text("8-64 characters, 1 uppercase, 1 digit")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    // Confirm Password
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Confirm Password")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        SecureField("Confirm your password", text: $confirmPassword)
                            .textContentType(.newPassword)
                            .textFieldStyle(.roundedBorder)
                        
                        if !confirmPassword.isEmpty && password != confirmPassword {
                            Text("Passwords do not match")
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    }
                    
                    // Register Button
                    Button {
                        Task {
                            await authManager.register(
                                fullName: fullName,
                                email: email,
                                password: password,
                                birthDate: birthDate,
                                grade: grade.isEmpty ? nil : grade
                            )
                        }
                    } label: {
                        HStack {
                            if authManager.loadingState.isLoading {
                                ProgressView()
                                    .tint(.white)
                            }
                            Text("Create Account")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!isFormValid || authManager.loadingState.isLoading)
                }
                .padding(.horizontal)
                
                // Back to login
                Button("Already have an account? Sign In") {
                    dismiss()
                }
                .foregroundColor(.blue)
            }
            .padding()
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                }
            }
        }
        .alert("Error", isPresented: $authManager.showError) {
            Button("OK") { authManager.dismissError() }
        } message: {
            Text(authManager.errorMessage)
        }
    }
    
    private var isFormValid: Bool {
        !fullName.isEmpty &&
        !email.isEmpty &&
        isValidEmail(email) &&
        !password.isEmpty &&
        password == confirmPassword &&
        passwordError == nil &&
        isValidPassword(password)
    }
    
    private func validatePassword(_ password: String) {
        if password.isEmpty {
            passwordError = nil
        } else if password.count < 8 {
            passwordError = "Password too short"
        } else if password.count > 64 {
            passwordError = "Password too long"
        } else if password.range(of: "[A-Z]", options: .regularExpression) == nil {
            passwordError = "Missing uppercase letter"
        } else if password.range(of: "[0-9]", options: .regularExpression) == nil {
            passwordError = "Missing digit"
        } else {
            passwordError = nil
        }
    }
    
    private func isValidPassword(_ password: String) -> Bool {
        guard password.count >= 8 && password.count <= 64 else { return false }
        let hasUppercase = password.range(of: "[A-Z]", options: .regularExpression) != nil
        let hasDigit = password.range(of: "[0-9]", options: .regularExpression) != nil
        return hasUppercase && hasDigit
    }
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"
        return email.range(of: emailRegex, options: .regularExpression) != nil
    }
}
