import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var alarmManager: AlarmManager

    var body: some View {
        ZStack {
            if !authViewModel.isAuthenticated {
                AuthView()
            } else if !appState.isOnboardingComplete {
                OnboardingView()
            } else {
                HomeView()
            }

            // Full-screen alarm overlay
            if alarmManager.isAlarmFiring {
                AlarmFiringView()
                    .transition(.opacity)
                    .zIndex(100)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: authViewModel.isAuthenticated)
        .animation(.easeInOut(duration: 0.3), value: appState.isOnboardingComplete)
        .animation(.easeInOut(duration: 0.2), value: alarmManager.isAlarmFiring)
    }
}

// MARK: - Auth View
struct AuthView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var isSignUp = false
    @State private var email = ""
    @State private var password = ""
    @State private var name = ""

    var body: some View {
        ZStack {
            Color.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 32) {
                    // Logo/Header
                    VStack(spacing: 16) {
                        Image(systemName: "alarm.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.accent)

                        Text("Wake Up Stakes")
                            .font(.largeTitle)
                            .foregroundColor(.textPrimary)

                        Text("Make snoozing cost you")
                            .font(.body)
                            .foregroundColor(.textSecondary)
                    }
                    .padding(.top, 60)
                    .padding(.bottom, 20)

                    // Form
                    VStack(spacing: 16) {
                        if isSignUp {
                            InputField(
                                icon: "person",
                                placeholder: "Name",
                                text: $name,
                                isSecure: false
                            )
                        }

                        InputField(
                            icon: "envelope",
                            placeholder: "Email",
                            text: $email,
                            isSecure: false,
                            keyboardType: .emailAddress
                        )

                        InputField(
                            icon: "lock",
                            placeholder: "Password",
                            text: $password,
                            isSecure: true
                        )

                        // Error Message
                        if let error = authViewModel.errorMessage {
                            Text(error)
                                .font(.footnote)
                                .foregroundColor(.danger)
                                .padding(.horizontal)
                        }

                        // Submit Button
                        Button {
                            submit()
                        } label: {
                            HStack {
                                if authViewModel.isLoading {
                                    ProgressView()
                                        .tint(.background)
                                } else {
                                    Text(isSignUp ? "Create Account" : "Sign In")
                                        .fontWeight(.semibold)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Color.accent)
                            .foregroundColor(.background)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .disabled(authViewModel.isLoading || email.isEmpty || password.isEmpty)

                        // Toggle
                        Button {
                            withAnimation {
                                isSignUp.toggle()
                                authViewModel.errorMessage = nil
                            }
                        } label: {
                            Text(isSignUp ? "Already have an account? Sign In" : "Don't have an account? Sign Up")
                                .font(.subheadline)
                                .foregroundColor(.accent)
                        }
                        .padding(.top, 8)
                    }
                    .padding(.horizontal, 24)
                }
            }
        }
    }

    private func submit() {
        Task {
            if isSignUp {
                await authViewModel.signUp(email: email, password: password, name: name.isEmpty ? nil : name)
            } else {
                await authViewModel.signIn(email: email, password: password)
            }
        }
    }
}

// MARK: - Input Field
struct InputField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    let isSecure: Bool
    var keyboardType: UIKeyboardType = .default

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.textMuted)
                .frame(width: 24)

            if isSecure {
                SecureField(placeholder, text: $text)
                    .foregroundColor(.textPrimary)
            } else {
                TextField(placeholder, text: $text)
                    .foregroundColor(.textPrimary)
                    .keyboardType(keyboardType)
                    .autocapitalization(.none)
            }
        }
        .padding()
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
        .environmentObject(AuthViewModel())
        .environmentObject(AlarmManager())
}
