import SwiftUI

struct OnboardingContainerView: View {
    @StateObject private var model = OnboardingViewModel()
    
    var body: some View {
        Group {
            switch model.step {
            case .login:
                LoginView(model: model)
            case .classSelection:
                ClassSelectionView(model: model)
            case .levelCheck:
                LevelCheckView(model: model)
            case .done:
                OnboardingCompleteView(selectedClasses: Array(model.selectedClasses))
            }
        }
        .animation(.easeInOut, value: model.step)
    }
}

struct LoginView: View {
    @ObservedObject var model: OnboardingViewModel
    @FocusState private var focusedField: Field?
    
    enum Field { case emailOrPhone, password }
    
    var body: some View {
        VStack(spacing: 24) {
            Text("Welcome")
                .font(.largeTitle).bold()
            
            VStack(alignment: .leading, spacing: 12) {
                TextField("Email or phone number", text: $model.emailOrPhone)
                    .keyboardType(.emailAddress)
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .submitLabel(.next)
                    .focused($focusedField, equals: .emailOrPhone)
                    .onSubmit { focusedField = .password }
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                
                SecureField("Password", text: $model.password)
                    .textContentType(.password)
                    .submitLabel(.go)
                    .focused($focusedField, equals: .password)
                    .onSubmit { Task { await model.login() } }
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            
            if let error = model.loginError {
                Text(error).foregroundStyle(.red).font(.footnote)
            }
            
            Button {
                Task { await model.login() }
            } label: {
                HStack {
                    if model.isLoggingIn {
                        ProgressView().tint(.white)
                    }
                    Text("Log In")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(model.isLoginValid ? Color.accentColor : Color.gray.opacity(0.4))
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .disabled(!model.isLoginValid || model.isLoggingIn)
            
            Spacer()
        }
        .padding()
    }
}

struct ClassSelectionView: View {
    @ObservedObject var model: OnboardingViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Choose your classes")
                .font(.title).bold()
                .padding(.top)
            
            ScrollView {
                FlowLayout(alignment: .leading, spacing: 12) {
                    ForEach(model.availableClasses, id: \.self) { className in
                        BubbleChip(title: className,
                                   isSelected: model.selectedClasses.contains(className)) {
                            model.toggleClass(className)
                        }
                    }
                }
                .padding(.vertical, 8)
            }
            
            if !model.selectedClasses.isEmpty {
                Text("Selected: " + model.selectedClasses.sorted().joined(separator: ", "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Button {
                model.proceedFromClassSelection()
            } label: {
                Text("Next")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(model.selectedClasses.isEmpty ? Color.gray.opacity(0.4) : Color.accentColor)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .disabled(model.selectedClasses.isEmpty)
        }
        .padding()
    }
}

struct BubbleChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.callout)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    Capsule(style: .continuous)
                        .fill(isSelected ? Color.accentColor : Color.secondary.opacity(0.15))
                )
                .foregroundStyle(isSelected ? .white : .primary)
                .overlay(
                    Capsule(style: .continuous)
                        .stroke(isSelected ? Color.accentColor : Color.secondary.opacity(0.3), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

// Flow layout that wraps chips to new lines
struct FlowLayout<Content: View>: View {
    let alignment: HorizontalAlignment
    let spacing: CGFloat
    @ViewBuilder var content: () -> Content
    
    init(alignment: HorizontalAlignment = .leading,
         spacing: CGFloat = 8,
         @ViewBuilder content: @escaping () -> Content) {
        self.alignment = alignment
        self.spacing = spacing
        self.content = content
    }
    
    var body: some View {
        _FlowLayout(spacing: spacing, content: content)
    }
}

private struct _FlowLayout<Content: View>: Layout {
    let spacing: CGFloat
    let content: () -> Content
    
    init(spacing: CGFloat, @ViewBuilder content: @escaping () -> Content) {
        self.spacing = spacing
        self.content = content
    }
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        layout(in: .zero, proposal: proposal, subviews: subviews, measuring: true)
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        layout(in: bounds, proposal: proposal, subviews: subviews, measuring: false)
    }
    
    @discardableResult
    private func layout(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, measuring: Bool) -> CGSize {
        let maxWidth = proposal.width ?? bounds.width
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            if !measuring {
                subview.place(at: CGPoint(x: bounds.minX + x, y: bounds.minY + y),
                              proposal: ProposedViewSize(width: size.width, height: size.height))
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth, height: y + rowHeight)
    }
}

struct LevelCheckView: View {
    @ObservedObject var model: OnboardingViewModel
    @State private var selectedOption: String? = nil
    private let options = ["Beginner", "Intermediate", "Advanced"]
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Level Check")
                .font(.title).bold()
            
            Text("Pick the level that best matches you for now.")
                .foregroundStyle(.secondary)
            
            ForEach(options, id: \.self) { option in
                Button {
                    selectedOption = option
                } label: {
                    HStack {
                        Text(option)
                            .fontWeight(.medium)
                        Spacer()
                        if selectedOption == option {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.accent)
                        }
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(selectedOption == option ? Color.accentColor.opacity(0.15) : Color.secondary.opacity(0.12))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(selectedOption == option ? Color.accentColor : Color.secondary.opacity(0.3), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
            
            Spacer()
            
            Button {
                model.quizAnswer = selectedOption ?? ""
                model.submitQuiz()
            } label: {
                Text("Finish")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background((selectedOption != nil) ? Color.accentColor : Color.gray.opacity(0.4))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .disabled(selectedOption == nil)
        }
        .padding()
    }
}

struct OnboardingCompleteView: View {
    let selectedClasses: [String]
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 56))
                .foregroundStyle(.green)
            Text("You're all set!")
                .font(.title).bold()
            if !selectedClasses.isEmpty {
                Text("Classes: " + selectedClasses.sorted().joined(separator: ", "))
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding()
    }
}

#Preview {
    OnboardingContainerView()
}
