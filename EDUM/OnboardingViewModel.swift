import Combine
import SwiftUI

enum OnboardingStep {
    case login
    case demographics
    case classSelection
    case difficultySelection
    case levelCheck
    case completion
    case done
}

// MARK: - Logger
private func log(_ message: String) {
    print("🧭 [OnboardingVM]", message)
}

@MainActor
final class OnboardingViewModel: ObservableObject {

    // MARK: - Navigation
    @Published var step: OnboardingStep = .login {
        didSet {
            log("STEP CHANGED → \(step)")
        }
    }

    // MARK: - Login
    @Published var emailOrPhone: String = ""
    @Published var password: String = ""
    @Published var age: String = ""
    @Published var grade: String = ""
    @Published var isLoggingIn: Bool = false
    @Published var loginError: String? = nil
    @Published var isSignUp: Bool = true

    // MARK: - Class selection
    @Published var availableClasses: [String] = [
        "Math", "Physics", "Chemistry", "Biology",
        "History", "Geography", "English", "Computer Science"
    ]
    @Published var selectedClasses: Set<String> = [] {
        didSet {
            log("Selected classes → \(selectedClasses)")
        }
    }

    // MARK: - Test
    @Published var selectedDifficulty: String = "Beginner"
    @Published var generatedQuestions: [Question] = [] {
        didSet {
            log("Questions loaded → \(generatedQuestions.count)")
        }
    }
    @Published var currentQuestionIndex: Int = 0 {
        didSet {
            log("Current question index → \(currentQuestionIndex)")
        }
    }
    @Published var userScore: Int = 0 {
        didSet {
            log("User score → \(userScore)")
        }
    }
    @Published var isLoadingTest: Bool = false
    @Published var testError: String? = nil

    // MARK: - Backend
    @Published var currentUser: User? = nil
    private let geminiService = GeminiService()
    private let backend = BackendService.shared

    // MARK: - Validation
    var isLoginValid: Bool {
        !emailOrPhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !password.isEmpty
    }

    // MARK: - LOGIN

    func login() async {
        guard isLoginValid else {
            log("login() blocked — invalid credentials")
            return
        }

        log("login() started | isSignUp = \(isSignUp)")
        isLoggingIn = true
        loginError = nil

        let trimmedEmail = emailOrPhone.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            let response: LoginResponse

            if isSignUp {
                log("Registering user...")
                response = try await backend.registerUser(
                    email: trimmedEmail,
                    fullName: trimmedEmail.components(separatedBy: "@").first ?? "Student",
                    password: password,
                    age: nil,
                    grade: nil
                )
            } else {
                log("Logging in user...")
                response = try await backend.loginUser(
                    email: trimmedEmail,
                    password: password
                )
            }

            currentUser = response.user
            log("Login success | userId = \(String(describing: currentUser?.id))")

            if isSignUp {
                log("FLOW → DEMOGRAPHICS")
                step = .demographics
            } else {
                log("FLOW → DONE (login)")
                step = .done
            }

        } catch {
            loginError = error.localizedDescription
            log("❌ login error → \(error.localizedDescription)")
        }

        isLoggingIn = false
    }

    // MARK: - DEMOGRAPHICS

    func submitDemographics() async {
        log("submitDemographics() age=\(age), grade=\(grade)")
        guard let userId = currentUser?.id else { return }
        guard !age.isEmpty, !grade.isEmpty else { return }

        do {
            let updatedUser = try await backend.updateUser(
                id: userId,
                age: Int(age),
                grade: grade
            )
            currentUser = updatedUser
            log("Demographics saved")
            step = .classSelection
        } catch {
            loginError = error.localizedDescription
            log("❌ demographics error → \(error.localizedDescription)")
        }
    }

    // MARK: - CLASS SELECTION

    func toggleClass(_ name: String) {
        log("toggleClass(\(name))")
        if selectedClasses.contains(name) {
            selectedClasses.remove(name)
        } else {
            selectedClasses.insert(name)
        }
    }

    func proceedFromClassSelection() {
        log("proceedFromClassSelection()")
        guard !selectedClasses.isEmpty else {
            log("⚠️ No classes selected")
            return
        }
        step = .difficultySelection
    }

    // MARK: - DIFFICULTY

    func proceedFromDifficultySelection(level: String) {
        log("Difficulty selected → \(level)")
        selectedDifficulty = level
        step = .levelCheck
        Task { await fetchEntranceTest() }
    }

    // MARK: - FETCH TEST

    func fetchEntranceTest() async {
        log("fetchEntranceTest() started")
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
            log("Test fetched successfully")
        } catch {
            testError = error.localizedDescription
            log("❌ Test fetch error → \(error.localizedDescription)")
        }

        isLoadingTest = false
    }

    // MARK: - ANSWERS

    func submitAnswer(_ index: Int) {
        log("submitAnswer(\(index))")
        guard currentQuestionIndex < generatedQuestions.count else {
            log("⚠️ submitAnswer out of bounds")
            return
        }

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

    // MARK: - COMPLETE TEST

    func completeTest() {
        log("completeTest()")
        log ("Final score = \(userScore)/\(generatedQuestions.count)")
        log ("Final classes = \(selectedClasses)")

        step = .completion


        if let userId = currentUser?.id {
            Task.detached {
                try? await BackendService.shared.saveAssessment(
                    userId: userId,
                    score: self.userScore,
                    total: self.generatedQuestions.count,
                    difficulty: self.selectedDifficulty
                )
            }
        }
    }

    func skipTest() {
        log("skipTest()")
        step = .done
    }

    // MARK: - LOGOUT

    func logout() {
        log("logout()")
        currentUser = nil
        step = .login
        emailOrPhone = ""
        password = ""
        selectedClasses.removeAll()
        generatedQuestions.removeAll()
        userScore = 0
    }
}
