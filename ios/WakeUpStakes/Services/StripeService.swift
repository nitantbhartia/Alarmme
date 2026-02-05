import Foundation

// MARK: - Stripe Configuration
enum StripeConfig {
    static let publishableKey = "YOUR_STRIPE_PUBLISHABLE_KEY"
    static let backendURL = "YOUR_BACKEND_URL" // Your backend that handles Stripe Connect
}

// MARK: - Stripe Error
enum StripeError: LocalizedError {
    case setupFailed(String)
    case paymentFailed(String)
    case accountNotConnected
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .setupFailed(let message):
            return "Setup failed: \(message)"
        case .paymentFailed(let message):
            return "Payment failed: \(message)"
        case .accountNotConnected:
            return "Please connect a payment method first"
        case .invalidResponse:
            return "Invalid response from server"
        }
    }
}

// MARK: - Stripe Connect Models
struct ConnectAccount: Codable {
    let id: String
    let chargesEnabled: Bool
    let payoutsEnabled: Bool
    let detailsSubmitted: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case chargesEnabled = "charges_enabled"
        case payoutsEnabled = "payouts_enabled"
        case detailsSubmitted = "details_submitted"
    }
}

struct PaymentIntent: Codable {
    let id: String
    let clientSecret: String
    let amount: Int
    let currency: String
    let status: String

    enum CodingKeys: String, CodingKey {
        case id
        case clientSecret = "client_secret"
        case amount
        case currency
        case status
    }
}

struct SetupIntent: Codable {
    let id: String
    let clientSecret: String

    enum CodingKeys: String, CodingKey {
        case id
        case clientSecret = "client_secret"
    }
}

// MARK: - Stripe Service
class StripeService: ObservableObject {
    static let shared = StripeService()

    @Published var isConnectAccountSetup = false
    @Published var hasPaymentMethod = false

    private init() {}

    // MARK: - Customer Setup

    /// Create or retrieve a Stripe customer for the user
    func getOrCreateCustomer(userId: String, email: String) async throws -> String {
        let endpoint = "\(StripeConfig.backendURL)/stripe/customers"
        let body: [String: String] = [
            "user_id": userId,
            "email": email
        ]

        let response: CustomerResponse = try await postRequest(url: endpoint, body: body)
        return response.customerId
    }

    /// Get a SetupIntent for adding a payment method
    func createSetupIntent(customerId: String) async throws -> SetupIntent {
        let endpoint = "\(StripeConfig.backendURL)/stripe/setup-intent"
        let body: [String: String] = [
            "customer_id": customerId
        ]

        return try await postRequest(url: endpoint, body: body)
    }

    /// List payment methods for a customer
    func listPaymentMethods(customerId: String) async throws -> [PaymentMethodInfo] {
        let endpoint = "\(StripeConfig.backendURL)/stripe/payment-methods?customer_id=\(customerId)"
        let response: PaymentMethodsResponse = try await getRequest(url: endpoint)
        return response.paymentMethods
    }

    // MARK: - Connect Account Setup (for receiving payments)

    /// Create a Stripe Connect account for receiving payments
    func createConnectAccount(userId: String, email: String) async throws -> ConnectAccountLink {
        let endpoint = "\(StripeConfig.backendURL)/stripe/connect/accounts"
        let body: [String: String] = [
            "user_id": userId,
            "email": email
        ]

        return try await postRequest(url: endpoint, body: body)
    }

    /// Get the onboarding link for Connect account setup
    func getConnectOnboardingLink(accountId: String) async throws -> String {
        let endpoint = "\(StripeConfig.backendURL)/stripe/connect/onboarding"
        let body: [String: String] = [
            "account_id": accountId
        ]

        let response: OnboardingLinkResponse = try await postRequest(url: endpoint, body: body)
        return response.url
    }

    /// Check if Connect account is fully set up
    func checkConnectAccountStatus(accountId: String) async throws -> ConnectAccount {
        let endpoint = "\(StripeConfig.backendURL)/stripe/connect/accounts/\(accountId)"
        return try await getRequest(url: endpoint)
    }

    // MARK: - Payments (P2P via Connect)

    /// Create a payment from one user to another
    func createTransfer(
        fromCustomerId: String,
        toAccountId: String,
        amount: Decimal,
        description: String
    ) async throws -> TransferResult {
        let endpoint = "\(StripeConfig.backendURL)/stripe/transfers"

        // Convert to cents
        let amountInCents = NSDecimalNumber(decimal: amount * 100).intValue

        let body: [String: Any] = [
            "from_customer_id": fromCustomerId,
            "to_account_id": toAccountId,
            "amount": amountInCents,
            "currency": "usd",
            "description": description
        ]

        return try await postRequest(url: endpoint, body: body)
    }

    /// Charge customer's default payment method
    func chargeCustomer(
        customerId: String,
        amount: Decimal,
        destinationAccountId: String?,
        description: String
    ) async throws -> ChargeResult {
        let endpoint = "\(StripeConfig.backendURL)/stripe/charges"

        let amountInCents = NSDecimalNumber(decimal: amount * 100).intValue

        var body: [String: Any] = [
            "customer_id": customerId,
            "amount": amountInCents,
            "currency": "usd",
            "description": description
        ]

        if let destinationId = destinationAccountId {
            body["destination_account_id"] = destinationId
        }

        return try await postRequest(url: endpoint, body: body)
    }

    // MARK: - Network Helpers

    private func getRequest<T: Decodable>(url: String) async throws -> T {
        guard let url = URL(string: url) else {
            throw StripeError.invalidResponse
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Add auth token if available
        if let token = UserDefaults.standard.string(forKey: "supabase_access_token") {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw StripeError.invalidResponse
        }

        return try JSONDecoder().decode(T.self, from: data)
    }

    private func postRequest<T: Decodable>(url: String, body: [String: Any]) async throws -> T {
        guard let url = URL(string: url) else {
            throw StripeError.invalidResponse
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Add auth token if available
        if let token = UserDefaults.standard.string(forKey: "supabase_access_token") {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw StripeError.invalidResponse
        }

        if !(200...299).contains(httpResponse.statusCode) {
            if let errorResponse = try? JSONDecoder().decode(ErrorResponse.self, from: data) {
                throw StripeError.paymentFailed(errorResponse.error)
            }
            throw StripeError.invalidResponse
        }

        return try JSONDecoder().decode(T.self, from: data)
    }
}

// MARK: - Response Models
struct CustomerResponse: Codable {
    let customerId: String

    enum CodingKeys: String, CodingKey {
        case customerId = "customer_id"
    }
}

struct PaymentMethodInfo: Codable, Identifiable {
    let id: String
    let brand: String
    let last4: String
    let expMonth: Int
    let expYear: Int
    let isDefault: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case brand
        case last4
        case expMonth = "exp_month"
        case expYear = "exp_year"
        case isDefault = "is_default"
    }
}

struct PaymentMethodsResponse: Codable {
    let paymentMethods: [PaymentMethodInfo]

    enum CodingKeys: String, CodingKey {
        case paymentMethods = "payment_methods"
    }
}

struct ConnectAccountLink: Codable {
    let accountId: String
    let onboardingUrl: String

    enum CodingKeys: String, CodingKey {
        case accountId = "account_id"
        case onboardingUrl = "onboarding_url"
    }
}

struct OnboardingLinkResponse: Codable {
    let url: String
}

struct TransferResult: Codable {
    let id: String
    let amount: Int
    let status: String
}

struct ChargeResult: Codable {
    let id: String
    let amount: Int
    let status: String
    let paid: Bool
}

struct ErrorResponse: Codable {
    let error: String
}
