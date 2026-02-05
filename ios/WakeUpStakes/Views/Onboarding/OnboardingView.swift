import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var viewModel = OnboardingViewModel()
    @State private var currentPage = 0

    var body: some View {
        ZStack {
            Color.background.ignoresSafeArea()

            VStack(spacing: 0) {
                // Page Content
                TabView(selection: $currentPage) {
                    OnboardingPage1()
                        .tag(0)

                    OnboardingPage2(selectedAmount: $viewModel.selectedStakeAmount)
                        .tag(1)

                    OnboardingPage3(
                        partnerEmail: $viewModel.partnerEmail,
                        isLoading: viewModel.isLoading
                    )
                    .tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.3), value: currentPage)

                // Bottom Section
                VStack(spacing: 20) {
                    // Page Indicators
                    HStack(spacing: 8) {
                        ForEach(0..<3, id: \.self) { index in
                            Circle()
                                .fill(index == currentPage ? Color.accent : Color.textMuted)
                                .frame(width: 8, height: 8)
                                .scaleEffect(index == currentPage ? 1.2 : 1.0)
                                .animation(.spring(response: 0.3), value: currentPage)
                        }
                    }

                    // Action Button
                    Button(action: handleNextAction) {
                        HStack(spacing: 12) {
                            if viewModel.isLoading {
                                ProgressView()
                                    .tint(.background)
                            }
                            Text(buttonTitle)
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(Color.accent)
                        .foregroundColor(.background)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .disabled(viewModel.isLoading)
                    .padding(.horizontal, 24)

                    // Skip Button (only on partner page)
                    if currentPage == 2 {
                        Button("Skip for now") {
                            completeOnboarding()
                        }
                        .font(.subheadline)
                        .foregroundColor(.textSecondary)
                    }
                }
                .padding(.bottom, 40)
            }
        }
        .alert("Error", isPresented: .constant(viewModel.errorMessage != nil)) {
            Button("OK") { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var buttonTitle: String {
        switch currentPage {
        case 0: return "Let's do this"
        case 1: return "Set my stake"
        case 2: return viewModel.partnerEmail.isEmpty ? "Continue" : "Invite partner"
        default: return "Continue"
        }
    }

    private func handleNextAction() {
        switch currentPage {
        case 0, 1:
            withAnimation {
                currentPage += 1
            }
        case 2:
            if viewModel.partnerEmail.isEmpty {
                completeOnboarding()
            } else {
                Task {
                    await viewModel.invitePartner()
                    if viewModel.errorMessage == nil {
                        completeOnboarding()
                    }
                }
            }
        default:
            break
        }
    }

    private func completeOnboarding() {
        // Save stake amount preference
        UserDefaults.standard.set(
            NSDecimalNumber(decimal: viewModel.selectedStakeAmount).doubleValue,
            forKey: "defaultStakeAmount"
        )

        withAnimation {
            appState.isOnboardingComplete = true
        }
    }
}

// MARK: - Page 1: Hook
struct OnboardingPage1: View {
    @State private var moneyOffset: CGFloat = 0
    @State private var showMoney = false

    var body: some View {
        VStack(spacing: 40) {
            Spacer()

            // Illustration
            ZStack {
                // Clock background
                Circle()
                    .fill(Color.surface)
                    .frame(width: 200, height: 200)

                // Alarm clock icon
                Image(systemName: "alarm.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.accent)

                // Flying money
                if showMoney {
                    ForEach(0..<3, id: \.self) { i in
                        Text("$")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(.ember)
                            .offset(
                                x: CGFloat([-40, 0, 40][i]) + moneyOffset * CGFloat([-0.5, 0, 0.5][i]),
                                y: -60 - moneyOffset
                            )
                            .opacity(1 - (moneyOffset / 100))
                    }
                }
            }
            .onAppear {
                withAnimation(.easeOut(duration: 2).repeatForever(autoreverses: false)) {
                    moneyOffset = 100
                }
                showMoney = true
            }

            VStack(spacing: 16) {
                Text("What if snoozing")
                    .font(.title)
                    .foregroundColor(.textPrimary)

                Text("cost you $5?")
                    .font(.largeTitle)
                    .foregroundColor(.accent)
            }

            Text("Real stakes. Real accountability.\nWake up or pay up.")
                .font(.body)
                .foregroundColor(.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, 32)
    }
}

// MARK: - Page 2: Stake Amount
struct OnboardingPage2: View {
    @Binding var selectedAmount: Decimal
    let amounts: [Decimal] = [1, 2, 5, 10]
    @State private var customAmount: String = ""
    @State private var showCustomInput = false

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 12) {
                Text("Pick your stake")
                    .font(.largeTitle)
                    .foregroundColor(.textPrimary)

                Text("How much does snoozing cost you?")
                    .font(.body)
                    .foregroundColor(.textSecondary)
            }

            // Amount Grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ForEach(amounts, id: \.self) { amount in
                    StakeAmountButton(
                        amount: amount,
                        isSelected: selectedAmount == amount && !showCustomInput,
                        action: {
                            showCustomInput = false
                            selectedAmount = amount
                            HapticManager.shared.impact(.medium)
                        }
                    )
                }
            }
            .padding(.horizontal, 24)

            // Custom Amount
            VStack(spacing: 12) {
                Button {
                    showCustomInput.toggle()
                    if showCustomInput {
                        customAmount = ""
                    }
                } label: {
                    HStack {
                        Text("Custom amount")
                            .font(.subheadline)
                        Image(systemName: showCustomInput ? "chevron.up" : "chevron.down")
                            .font(.caption)
                    }
                    .foregroundColor(.accent)
                }

                if showCustomInput {
                    HStack {
                        Text("$")
                            .font(.title2)
                            .foregroundColor(.textSecondary)

                        TextField("0", text: $customAmount)
                            .font(.title2)
                            .keyboardType(.decimalPad)
                            .foregroundColor(.textPrimary)
                            .onChange(of: customAmount) { newValue in
                                if let value = Decimal(string: newValue) {
                                    selectedAmount = value
                                }
                            }
                    }
                    .padding()
                    .background(Color.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 24)
                }
            }

            // Info text
            VStack(spacing: 8) {
                Text("Your selected stake:")
                    .font(.footnote)
                    .foregroundColor(.textMuted)

                Text("$\(NSDecimalNumber(decimal: selectedAmount).stringValue) per snooze")
                    .font(.title2)
                    .foregroundColor(.ember)
            }
            .padding(.top, 8)

            Spacer()
            Spacer()
        }
    }
}

struct StakeAmountButton: View {
    let amount: Decimal
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text("$\(NSDecimalNumber(decimal: amount).intValue)")
                    .font(.stakeAmount)
                    .foregroundColor(isSelected ? .background : .textPrimary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 72)
            .background(isSelected ? Color.accent : Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isSelected ? Color.clear : Color.textMuted.opacity(0.3), lineWidth: 1)
            )
        }
    }
}

// MARK: - Page 3: Partner Invitation
struct OnboardingPage3: View {
    @Binding var partnerEmail: String
    let isLoading: Bool

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Partner illustration
            ZStack {
                Circle()
                    .fill(Color.surface)
                    .frame(width: 120, height: 120)

                Image(systemName: "person.2.fill")
                    .font(.system(size: 48))
                    .foregroundColor(.accent)
            }

            VStack(spacing: 12) {
                Text("Add an accountability partner")
                    .font(.title2)
                    .foregroundColor(.textPrimary)
                    .multilineTextAlignment(.center)

                Text("When you snooze, they get paid.\nNothing like a little friendly pressure.")
                    .font(.body)
                    .foregroundColor(.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }

            // Email Input
            VStack(alignment: .leading, spacing: 8) {
                Text("Partner's email")
                    .font(.footnote)
                    .foregroundColor(.textMuted)

                TextField("sarah@example.com", text: $partnerEmail)
                    .font(.body)
                    .foregroundColor(.textPrimary)
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .autocapitalization(.none)
                    .padding()
                    .background(Color.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .padding(.horizontal, 24)

            // Info
            HStack(spacing: 12) {
                Image(systemName: "info.circle")
                    .foregroundColor(.textMuted)

                Text("They'll need to sign up to receive payments")
                    .font(.footnote)
                    .foregroundColor(.textMuted)
            }
            .padding(.horizontal, 24)

            Spacer()
            Spacer()
        }
    }
}

// MARK: - View Model
class OnboardingViewModel: ObservableObject {
    @Published var selectedStakeAmount: Decimal = 5
    @Published var partnerEmail: String = ""
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let supabase = SupabaseService.shared

    func invitePartner() async {
        guard !partnerEmail.isEmpty else { return }

        await MainActor.run { isLoading = true }

        do {
            _ = try await supabase.invitePartner(email: partnerEmail)
        } catch let error as SupabaseError {
            await MainActor.run {
                if case .notFound = error {
                    errorMessage = "No user found with that email. They'll need to sign up first."
                } else {
                    errorMessage = error.localizedDescription
                }
            }
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
            }
        }

        await MainActor.run { isLoading = false }
    }
}

#Preview {
    OnboardingView()
        .environmentObject(AppState())
}
