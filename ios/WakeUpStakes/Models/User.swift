import Foundation

struct User: Codable, Identifiable, Equatable {
    let id: String
    var email: String
    var name: String?
    var avatarUrl: String?
    var stripeAccountId: String?
    var stripeCustomerId: String?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case email
        case name
        case avatarUrl = "avatar_url"
        case stripeAccountId = "stripe_account_id"
        case stripeCustomerId = "stripe_customer_id"
        case createdAt = "created_at"
    }

    static let preview = User(
        id: "preview-user-id",
        email: "user@example.com",
        name: "Alex",
        avatarUrl: nil,
        stripeAccountId: nil,
        stripeCustomerId: nil,
        createdAt: Date()
    )
}

struct Partner: Codable, Identifiable {
    let id: String
    let email: String
    var name: String?
    var avatarUrl: String?

    enum CodingKeys: String, CodingKey {
        case id
        case email
        case name
        case avatarUrl = "avatar_url"
    }

    var displayName: String {
        name ?? email.components(separatedBy: "@").first ?? "Partner"
    }

    var initials: String {
        let components = (name ?? email).components(separatedBy: " ")
        if components.count >= 2 {
            return String(components[0].prefix(1) + components[1].prefix(1)).uppercased()
        }
        return String((name ?? email).prefix(2)).uppercased()
    }

    static let preview = Partner(
        id: "partner-id",
        email: "sarah@example.com",
        name: "Sarah",
        avatarUrl: nil
    )
}
