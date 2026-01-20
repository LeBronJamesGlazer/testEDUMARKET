import SwiftUI

struct ProfileView: View {
    let user: User
    let onLogout: () -> Void
    
    var body: some View {
        NavigationView {
            List {
                Section {
                    HStack(spacing: 16) {
                        Circle()
                            .fill(Color.gray.opacity(0.2))
                            .frame(width: 60, height: 60)
                            .overlay(Text(String(user.full_name.prefix(1))).font(.title).bold())
                        
                        VStack(alignment: .leading) {
                            Text(user.full_name)
                                .font(.headline)
                            Text(user.email)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                Section("Account") {
                    HStack {
                        Text("Role")
                        Spacer()
                        Text(user.role?.capitalized ?? "Student")
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Text("Subscription")
                        Spacer()
                        Text("Active") // Placeholder logic
                            .foregroundStyle(.green)
                    }
                }
                
                Section {
                    Button(role: .destructive, action: onLogout) {
                        Text("Log Out")
                    }
                }
            }
            .navigationTitle("Profile")
        }
    }
}

#Preview {
    let makeView: () -> ProfileView = {
        let mockUser = User(
            id: 1,
            email: "jane@example.com",
            full_name: "Jane Doe",
            age: 12,
            grade: "12",
            role: "11"
        )
        return ProfileView(user: mockUser, onLogout: {})
    }
    makeView()
}
