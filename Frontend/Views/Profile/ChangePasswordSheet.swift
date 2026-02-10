//
//  ChangePasswordSheet.swift
//  edum_front
//
//  Sheet for changing user password
//

import SwiftUI

struct ChangePasswordSheet: View {
    let onChange: (String, String) async throws -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var oldPassword = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var errorMessage: String?
    @State private var isSaving = false
    @State private var showSuccess = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("Current Password", text: $oldPassword)
                } header: {
                    Text("Current Password")
                }
                
                Section {
                    SecureField("New Password", text: $newPassword)
                    SecureField("Confirm New Password", text: $confirmPassword)
                } header: {
                    Text("New Password")
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Password must contain:")
                        Text("• At least 8 characters")
                        Text("• At least 1 uppercase letter")
                        Text("• At least 1 number")
                    }
                }
                
                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("Change Password")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            await save()
                        }
                    }
                    .disabled(!isValid || isSaving)
                }
            }
            .alert("Success", isPresented: $showSuccess) {
                Button("OK") { dismiss() }
            } message: {
                Text("Your password has been changed successfully.")
            }
        }
    }
    
    private var isValid: Bool {
        !oldPassword.isEmpty &&
        !newPassword.isEmpty &&
        newPassword == confirmPassword &&
        validateNewPassword(newPassword)
    }
    
    private func validateNewPassword(_ password: String) -> Bool {
        // 8-64 chars
        if password.count < 8 || password.count > 64 { return false }
        
        // At least 1 uppercase
        let hasUppercase = password.rangeOfCharacter(from: .uppercaseLetters) != nil
        if !hasUppercase { return false }
        
        // At least 1 digit
        let hasDigit = password.rangeOfCharacter(from: .decimalDigits) != nil
        if !hasDigit { return false }
        
        return true
    }
    
    private func save() async {
        isSaving = true
        errorMessage = nil
        
        do {
            try await onChange(oldPassword, newPassword)
            showSuccess = true
        } catch {
            if let networkError = error as? NetworkError {
                switch networkError {
                case .badRequest:
                    errorMessage = "Incorrect current password."
                case .serverError(let statusCode, _):
                    if statusCode == 422 {
                        errorMessage = "New password does not meet requirements."
                    } else {
                        errorMessage = error.localizedDescription
                    }
                default:
                    errorMessage = error.localizedDescription
                }
            } else {
                errorMessage = error.localizedDescription
            }
        }
        
        isSaving = false
    }
}
