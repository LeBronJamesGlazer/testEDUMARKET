import SwiftUI
import UIKit

// MARK: - Onboarding Container

struct OnboardingContainerView: View {
    @ObservedObject var model: OnboardingViewModel
    @State private var showCompletion = false

    var body: some View {
        ZStack {
            Color(UIColor.systemGroupedBackground)
                .ignoresSafeArea()

            ZStack {
                switch model.step {
                case .login:
                    LoginView(model: model)
                case .demographics:
                    DemographicsView(model: model)
                case .classSelection:
                    ClassSelectionView(model: model)
                case .difficultySelection:
                    DifficultySelectionView(model: model)
                case .levelCheck:
                    LevelCheckView(model: model)
                case .completion:
                    OnboardingCompleteView(
                        selectedClasses: Array(model.selectedClasses),
                        score: model.userScore,
                        totalQuestions: model.generatedQuestions.count,
                        onFinish: {
                                    model.step = .done
                                }
                    )
                case .done:
                    EmptyView()
                }
            }
        }
        .onChange(of: model.step) { _, newStep in
            if newStep == .done {
                print("🧭 [Container] PRESENTING COMPLETION SCREEN")
                showCompletion = true
            }
        }
    }
}

// MARK: - Login View
struct LoginView: View {
    @ObservedObject var model: OnboardingViewModel
    @FocusState private var focusedField: Field?
    
    enum Field { case emailOrPhone, password }
    
    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            
            VStack(spacing: 10) {
                Image(systemName: "graduationcap.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(Color.accentColor)
                    .padding(.bottom, 10)
                
                Text("Welcome to EDUM")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                
                Text(model.isSignUp ? "Create an account to start learning" : "Welcome back!")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            
            Picker("Mode", selection: $model.isSignUp) {
                Text("Sign Up").tag(true)
                Text("Log In").tag(false)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            
            VStack(spacing: 16) {
                TextField("Email", text: $model.emailOrPhone)
                    .keyboardType(.emailAddress)
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .padding()
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                    .focused($focusedField, equals: .emailOrPhone)
                    .onSubmit { focusedField = .password }
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                    )
                
                SecureField("Password", text: $model.password)
                    .textContentType(.password)
                    .padding()
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                    .focused($focusedField, equals: .password)
                    .onSubmit { Task { await model.login() } }
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                    )
            }
            .padding(.horizontal)
            
            if let error = model.loginError {
                Text(error)
                    .foregroundStyle(.red)
                    .font(.caption)
                    .padding(.top, -10)
            }
            
            Button {
                Task { await model.login() }
            } label: {
                HStack {
                    if model.isLoggingIn {
                        ProgressView().tint(.white).padding(.trailing, 5)
                    }
                    Text(model.isSignUp ? "Create Account" : "Log In")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(model.isLoginValid ? Color.accentColor : Color.gray.opacity(0.3))
                .foregroundStyle(.white)
                .cornerRadius(14)
            }
            .disabled(!model.isLoginValid || model.isLoggingIn)
            .padding(.horizontal)
            
            Spacer()
        }
        .padding()
    }
}

// MARK: - Demographics View
struct DemographicsView: View {
    @ObservedObject var model: OnboardingViewModel
    let grades = (1...12).map { "\($0)" } + ["University", "Other"]
    
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            
            Text("Tell us about you")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("This helps us personalize your learning experience.")
                .foregroundStyle(.secondary)
            
            VStack(alignment: .leading, spacing: 16) {
                Text("Age")
                    .font(.headline)
                TextField("Your Age", text: $model.age)
                    .keyboardType(.numberPad)
                    .padding()
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                
                Text("Grade / Status")
                    .font(.headline)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(grades, id: \.self) { grade in
                            Button {
                                model.grade = grade
                            } label: {
                                Text(grade)
                                    .fontWeight(.medium)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                    .background(model.grade == grade ? Color.accentColor : Color(UIColor.secondarySystemGroupedBackground))
                                    .foregroundStyle(model.grade == grade ? .white : .primary)
                                    .cornerRadius(10)
                            }
                        }
                    }
                }
            }
            .padding()
            
            Spacer()
            
            Button {
                Task { await model.submitDemographics() }
            } label: {
                Text("Continue")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(!model.age.isEmpty && !model.grade.isEmpty ? Color.accentColor : Color.gray.opacity(0.3))
                    .foregroundStyle(.white)
                    .cornerRadius(14)
            }
            .disabled(model.age.isEmpty || model.grade.isEmpty)
            .padding()
        }
        .padding()
    }
}

// MARK: - Class Selection View

struct ClassSelectionView: View {
    @ObservedObject var model: OnboardingViewModel

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            
            // Header
            VStack(alignment: .leading, spacing: 8) {
                ProgressView(value: 0.33)
                    .tint(.accentColor)
                
                Text("Interests")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Select the subjects you want to master.")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)
            .padding(.top, 16)
            
            // Grid
            ScrollViewReader{_ in 
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(model.availableClasses, id: \.self) { className in
                            ClassCardItem(
                                className: className,
                                isSelected: model.selectedClasses.contains(className)
                            ) {
                                haptic()
                                model.toggleClass(className)
                            }
                        }
                    }
                    .padding()
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            bottomBar
        }
    }

    // Bottom Bar
    private var bottomBar: some View {
        VStack(spacing: 12) {
            Button {
                model.proceedFromClassSelection()
            } label: {
                Text("Continue")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        model.selectedClasses.isEmpty
                        ? Color.gray.opacity(0.3)
                        : Color.accentColor
                    )
                    .foregroundStyle(.white)
                    .cornerRadius(16)
            }
            .disabled(model.selectedClasses.isEmpty)

            Text("\(model.selectedClasses.count) selected")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.ultraThinMaterial)
    }

    private func haptic() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

// MARK: - Class Card Item

private struct ClassCardItem: View {
    let className: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                Image(systemName: iconName)
                    .font(.title2)
                    .foregroundStyle(isSelected ? .white : .accentColor)

                Text(className)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(isSelected ? .white : .primary)
            }
            .frame(maxWidth: .infinity, minHeight: 96)
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(isSelected
                          ? Color.accentColor
                          : Color(UIColor.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            )
            .animation(.easeInOut(duration: 0.2), value: isSelected)
        }
        .buttonStyle(.plain)
    }

    private var iconName: String {
        switch className.lowercased() {
        case "math": return "function"
        case "physics": return "atom"
        case "biology": return "leaf"
        case "chemistry": return "flask"
        case "programming": return "chevron.left.slash.chevron.right"
        case "history": return "clock"
        default: return "book"
        }
    }
}

// MARK: - Difficulty Selection View

struct DifficultySelectionView: View {
    @ObservedObject var model: OnboardingViewModel
    @State private var selectedLevel: String? = nil

    private let levels = ["Beginner", "Intermediate", "Advanced"]

    var body: some View {
        VStack(spacing: 24) {

            VStack(spacing: 8) {
                ProgressView(value: 0.66)
                    .tint(.accentColor)

                Text("Select Difficulty")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("Choose the level that best fits your knowledge.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top)

            VStack(spacing: 16) {
                ForEach(levels, id: \.self) { level in
                    DifficultyCard(
                        level: level,
                        isSelected: selectedLevel == level
                    ) {
                        haptic()
                        selectedLevel = level
                    }
                }
            }
            .padding()

            Spacer()

            Button {
                if let level = selectedLevel {
                    model.proceedFromDifficultySelection(level: level)
                }
            } label: {
                Text("Start Assessment")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        selectedLevel == nil
                        ? Color.gray.opacity(0.3)
                        : Color.accentColor
                    )
                    .foregroundStyle(.white)
                    .cornerRadius(16)
            }
            .disabled(selectedLevel == nil)
            .padding(.horizontal)
            .padding(.bottom)
        }
        .padding()
    }

    private func haptic() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

// MARK: - Difficulty Card

private struct DifficultyCard: View {
    let level: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(level)
                    .font(.title3)
                    .fontWeight(.bold)

                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(isSelected
                          ? Color.accentColor.opacity(0.15)
                          : Color(UIColor.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            )
            .animation(.easeInOut(duration: 0.2), value: isSelected)
        }
        .buttonStyle(.plain)
    }

    private var description: String {
        switch level {
        case "Beginner": return "New to the subject"
        case "Intermediate": return "Know the basics"
        case "Advanced": return "Deep understanding"
        default: return ""
        }
    }
}

// MARK: - Level Check View (Gemini Integrated)
struct LevelCheckView: View {
    @ObservedObject var model: OnboardingViewModel
    
    var body: some View {
        VStack {
            if model.isLoadingTest {
                LoadingView()
            } else if let error = model.testError {
                ErrorView(error: error, retryAction: {
                    Task { await model.fetchEntranceTest() }
                }, skipAction: {
                    model.skipTest()
                })
            } else if !model.generatedQuestions.isEmpty {
                QuizView(model: model)
            } else {
                // Fallback / Empty state
                Text("No questions generated.")
                Button("Skip") { model.skipTest() }
            }
        }
        .padding()
    }
}

private struct LoadingView: View {
    var body: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
            Text("Generating your personalized entrance test...")
                .font(.headline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }
}

private struct ErrorView: View {
    let error: String
    let retryAction: () -> Void
    let skipAction: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.largeTitle)
                .foregroundStyle(.orange)
            
            Text("Oops!")
                .font(.title2).bold()
            
            Text(error)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            
            Button("Try Again", action: retryAction)
                .buttonStyle(.borderedProminent)
            
            Button("Skip Test", action: skipAction)
                .foregroundStyle(.secondary)
        }
    }
}

private struct QuizView: View {
    @ObservedObject var model: OnboardingViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            // Header
            HStack {
                Text("Question \(model.currentQuestionIndex + 1) of \(model.generatedQuestions.count)")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                
                Spacer()
                
                Button("Skip") {
                    withAnimation {
                        model.skipTest()
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            
            // Question
            let question = model.generatedQuestions[model.currentQuestionIndex]
            
            Text(question.question)
                .font(.title3)
                .fontWeight(.semibold)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 8)
            
            // Options
            VStack(spacing: 12) {
                ForEach(0..<question.options.count, id: \.self) { index in
                    Button {
                        withAnimation {
                            model.submitAnswer(index)
                        }
                    } label: {
                        HStack {
                            Text(question.options[index])
                                .font(.body)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.secondary.opacity(0.5))
                        }
                        .padding()
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(12)
                        .shadow(color: Color.black.opacity(0.03), radius: 2, x: 0, y: 1)
                    }
                    .buttonStyle(.plain)
                }
            }
            
            Spacer()
        }
        .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
    }
}

// MARK: - Completion View
struct OnboardingCompleteView: View {
    let selectedClasses: [String]
    let score: Int
    let totalQuestions: Int
    let onFinish: () -> Void

    @State private var animate = false

    var body: some View {
        VStack(spacing: 30) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.1))
                    .frame(width: 120, height: 120)
                    .scaleEffect(animate ? 1 : 0.6)

                Image(systemName: "checkmark")
                    .font(.system(size: 50, weight: .bold))
                    .foregroundStyle(.green)
                    .scaleEffect(animate ? 1 : 0.6)
            }
            .onAppear {
                withAnimation(.spring(dampingFraction: 0.5)) {
                    animate = true
                }
            }

            VStack(spacing: 12) {
                Text("You're all set!")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                if totalQuestions > 0 {
                    Text("Level Assessment: \(score)/\(totalQuestions)")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
            }

            if !selectedClasses.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Your Subjects")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)

                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 100), spacing: 8)],
                        spacing: 8
                    ) {
                        ForEach(selectedClasses, id: \.self) { item in
                            Text(item)
                                .font(.subheadline)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.accentColor.opacity(0.1))
                                .foregroundStyle(Color.accentColor)
                                .cornerRadius(8)
                        }
                    }
                }
                .padding()
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(16)
                .padding(.horizontal)
            }

            Spacer()

            Button {
                // TODO: перейти в MainTabView
                onFinish()
            } label: {
                Text("Start Learning")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundStyle(.white)
                    .cornerRadius(14)
            }
            .padding(.horizontal)
            .padding(.bottom)
        }
    }
}

    
    #Preview {
        OnboardingContainerView(model: OnboardingViewModel())
    }
