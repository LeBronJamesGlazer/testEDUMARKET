import Combine
import SwiftUI

enum OnboardingStep {
    case login
    case demographics
    case classSelection
    case difficultySelection
    case levelCheck
    case done
}

@MainActor
final class OnboardingViewModel: ObservableObject {
    @Published var step: OnboardingStep = .login
    
    // Login
    @Published var emailOrPhone: String = ""
    @Published var password: String = ""
    @Published var age: String = ""
    @Published var grade: String = "" // "1"..."12", "University", "Other"
    @Published var isLoggingIn: Bool = false
    @Published var loginError: String? = nil
    @Published var isSignUp: Bool = true // Toggle between Sign Up and Login
    
    // Class selection
    @Published var availableClasses: [String] = [
        "Math", "Physics", "Chemistry", "Biology",
        "History", "Geography", "English", "Computer Science"
    ]
    @Published var selectedClasses: Set<String> = []
    
    // Level check
    @Published var selectedDifficulty: String = "Beginner"
    @Published var generatedQuestions: [Question] = []
    @Published var currentQuestionIndex: Int = 0
    @Published var userScore: Int = 0
    @Published var isLoadingTest: Bool = false
    @Published var testError: String? = nil
    
    // Backend Connection
    @Published var currentUser: User? = nil
    private let geminiService = GeminiService()
    private let backend = BackendService.shared
    
    var isLoginValid: Bool {
        return !emailOrPhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
               !password.isEmpty
    }
    
    func login() async {
        guard isLoginValid else { return }
        isLoggingIn = true
        loginError = nil
        
        let trimmedEmail = emailOrPhone.trimmingCharacters(in: .whitespacesAndNewlines)
        
        do {
            let response: LoginResponse
            if isSignUp {
                // For sign up, we just create the account first. Demographics come next.
                response = try await backend.registerUser(
                    email: trimmedEmail, 
                    fullName: trimmedEmail.components(separatedBy: "@").first ?? "Student", 
                    password: password,
                    age: nil,
                    grade: nil
                )
            } else {
                response = try await backend.loginUser(
                    email: trimmedEmail,
                    password: password
                )
            }
            currentUser = response.user
            
            // Check if demographics needed
            if (currentUser?.age == nil || currentUser?.grade == nil) {
                step = .demographics
            } else if response.has_assessment {
                step = .done
            } else {
                step = .classSelection
            }
        } catch {
            loginError = "Error: \(error.localizedDescription)"
        }
        
        isLoggingIn = false
    }
    
    func submitDemographics() async {
        guard let userId = currentUser?.id else { return }
        // Simple validation
        if age.isEmpty || grade.isEmpty { return }
        
        do {
            let updatedUser = try await backend.updateUser(id: userId, age: Int(age), grade: grade)
            currentUser = updatedUser
            step = .classSelection
        } catch {
            loginError = "Update failed: \(error.localizedDescription)"
        }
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
        step = .difficultySelection
    }
    
    func proceedFromDifficultySelection(level: String) {
        selectedDifficulty = level
        step = .levelCheck
        Task {
            await fetchEntranceTest()
        }
    }
    
    func fetchEntranceTest() async {
        isLoadingTest = true
        testError = nil
        generatedQuestions = []
        currentQuestionIndex = 0
        userScore = 0
        
        do {
            generatedQuestions = try await geminiService.generateEntranceTest(
                for: Array(selectedClasses), 
                difficulty: selectedDifficulty,
                age: Int(age),
                grade: grade
            )
        } catch {
            print("Error fetching entrance test: \(error)")
            // Show the actual error description for debugging
            testError = "Error: \(error.localizedDescription)"
        }
        
        isLoadingTest = false
    }
    
    func submitAnswer(_ index: Int) {
        let question = generatedQuestions[currentQuestionIndex]
        if index == question.correctAnswerIndex {
            userScore += 1
        }
        
        if currentQuestionIndex < generatedQuestions.count - 1 {
            currentQuestionIndex += 1
        } else {
            completeTest()
        }
    }
    
    func completeTest() {
        step = .done
        
        // Save result to Postgres
        if let userId = currentUser?.id {
            Task {
                try? await backend.saveAssessment(
                    userId: userId, 
                    score: userScore, 
                    total: generatedQuestions.count, 
                    difficulty: selectedDifficulty
                )
            }
        }
    }
    
    func skipTest() {
        step = .done
    }
    
    func logout() {
        currentUser = nil
        step = .login
        emailOrPhone = ""
        password = ""
    }
}

