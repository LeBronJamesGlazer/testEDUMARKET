//
//  LoginView.swift
//  edum_front
//
//  Login screen
//

import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var email = ""
    @State private var password = ""
    @State private var showingRegister = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()
                
                // Logo
                VStack(spacing: 8) {
                    Image(systemName: "book.circle.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)
                    
                    Text("EduMarket")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Learn anything, anywhere")
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Form
                VStack(spacing: 16) {
                    TextField("Email", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .textFieldStyle(.roundedBorder)
                    
                    SecureField("Password", text: $password)
                        .textContentType(.password)
                        .textFieldStyle(.roundedBorder)
                    
                    Button {
                        Task { await authManager.login(email: email, password: password) }
                    } label: {
                        HStack {
                            if authManager.loadingState.isLoading {
                                ProgressView()
                                    .tint(.white)
                            }
                            Text("Sign In")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(email.isEmpty || password.isEmpty || authManager.loadingState.isLoading)
                }
                .padding(.horizontal)
                
                // Register link
                HStack {
                    Text("Don't have an account?")
                        .foregroundColor(.secondary)
                    Button("Sign Up") {
                        showingRegister = true
                    }
                }
                
                Spacer()
            }
            .padding()
            .navigationDestination(isPresented: $showingRegister) {
                RegisterView()
            }
            .alert("Error", isPresented: $authManager.showError) {
                Button("OK") { authManager.dismissError() }
            } message: {
                Text(authManager.errorMessage)
            }
        }
    }
}
