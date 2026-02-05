import SwiftUI
import Combine

@MainActor
class AuthViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let supabase = SupabaseService.shared
    private var cancellables = Set<AnyCancellable>()

    init() {
        // Observe Supabase auth state
        supabase.$isAuthenticated
            .receive(on: DispatchQueue.main)
            .assign(to: &$isAuthenticated)

        supabase.$currentUser
            .receive(on: DispatchQueue.main)
            .assign(to: &$currentUser)
    }

    func signUp(email: String, password: String, name: String?) async {
        guard validateInput(email: email, password: password) else { return }

        isLoading = true
        errorMessage = nil

        do {
            _ = try await supabase.signUp(email: email, password: password, name: name)
            // Request notification permissions after signup
            _ = await NotificationService.shared.requestAuthorization()
            NotificationService.shared.registerCategories()
        } catch let error as SupabaseError {
            errorMessage = error.localizedDescription
        } catch {
            errorMessage = "An unexpected error occurred"
        }

        isLoading = false
    }

    func signIn(email: String, password: String) async {
        guard validateInput(email: email, password: password) else { return }

        isLoading = true
        errorMessage = nil

        do {
            _ = try await supabase.signIn(email: email, password: password)
            // Request notification permissions after login
            _ = await NotificationService.shared.requestAuthorization()
            NotificationService.shared.registerCategories()
        } catch let error as SupabaseError {
            errorMessage = error.localizedDescription
        } catch {
            errorMessage = "An unexpected error occurred"
        }

        isLoading = false
    }

    func signOut() {
        supabase.signOut()
    }

    private func validateInput(email: String, password: String) -> Bool {
        if email.isEmpty {
            errorMessage = "Please enter your email"
            return false
        }

        if !email.contains("@") {
            errorMessage = "Please enter a valid email"
            return false
        }

        if password.isEmpty {
            errorMessage = "Please enter your password"
            return false
        }

        if password.count < 6 {
            errorMessage = "Password must be at least 6 characters"
            return false
        }

        return true
    }
}
