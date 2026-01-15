import SwiftUI

enum OnboardingStep {
    case login
    case classSelection
    case levelCheck
    case done
}

@MainActor
final class OnboardingViewModel: ObservableObject {
    @Published var step: OnboardingStep = .login
    
    // Login
    @Published var emailOrPhone: String = ""
    @Published var password: String = ""
    @Published var isLoggingIn: Bool = false
    @Published var loginError: String? = nil
    
    // Class selection
    @Published var availableClasses: [String] = [
        "Math", "Physics", "Chemistry", "Biology",
        "History", "Geography", "English", "Computer Science"
    ]
    @Published var selectedClasses: Set<String> = []
    
    // Level check (placeholder)
    @Published var quizAnswer: String = ""
    
    var isLoginValid: Bool {
        !emailOrPhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !password.isEmpty
    }
    
    func login() async {
        guard isLoginValid else { return }
        isLoggingIn = true
        loginError = nil
        
        // Simulate network call
        try? await Task.sleep(nanoseconds: 800_000_000)
        isLoggingIn = false
        
        // TODO: Replace with real authentication.
        step = .classSelection
    }
    
    func toggleClass(_ name: String) {
        if selectedClasses.contains(name) {
            selectedClasses.remove(name)
        } else {
            selectedClasses.insert(name)
        }
    }
    
    func proceedFromClassSelection() {
        guard !selectedClasses.isEmpty else { return }
        step = .levelCheck
    }
    
    func submitQuiz() {
        // TODO: Handle quiz submission logic
        step = .done
    }
}
