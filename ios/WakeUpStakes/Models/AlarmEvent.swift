import Foundation

struct AlarmEvent: Codable, Identifiable {
    let id: String
    let alarmId: String
    let date: Date
    var result: AlarmResult
    var snoozeCount: Int
    var totalPaid: Decimal
    var partnerPaidTo: String?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case alarmId = "alarm_id"
        case date
        case result
        case snoozeCount = "snooze_count"
        case totalPaid = "total_paid"
        case partnerPaidTo = "partner_paid_to"
        case createdAt = "created_at"
    }

    static let preview = AlarmEvent(
        id: "event-1",
        alarmId: "alarm-1",
        date: Date(),
        result: .wokeUp,
        snoozeCount: 0,
        totalPaid: 0,
        partnerPaidTo: nil,
        createdAt: Date()
    )
}

enum AlarmResult: String, Codable {
    case wokeUp = "woke_up"
    case snoozed = "snoozed"
    case dismissed = "dismissed"
    case missed = "missed"
}

struct Partnership: Codable, Identifiable {
    let id: String
    let stakerId: String
    let partnerId: String
    var status: PartnershipStatus
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case stakerId = "staker_id"
        case partnerId = "partner_id"
        case status
        case createdAt = "created_at"
    }
}

enum PartnershipStatus: String, Codable {
    case pending
    case active
    case declined
    case ended
}

struct Streak: Codable, Identifiable {
    var id: String { odurI }
    let userId: String
    var currentStreak: Int
    var longestStreak: Int
    var lastWakeDate: Date?
    let createdAt: Date
    var updatedAt: Date

    private let odurI: String

    enum CodingKeys: String, CodingKey {
        case odurI = "id"
        case userId = "user_id"
        case currentStreak = "current_streak"
        case longestStreak = "longest_streak"
        case lastWakeDate = "last_wake_date"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    static let empty = Streak(
        odurI: "new",
        userId: "",
        currentStreak: 0,
        longestStreak: 0,
        lastWakeDate: nil,
        createdAt: Date(),
        updatedAt: Date()
    )

    static let preview = Streak(
        odurI: "streak-1",
        userId: "user-1",
        currentStreak: 14,
        longestStreak: 21,
        lastWakeDate: Date(),
        createdAt: Date(),
        updatedAt: Date()
    )
}

struct Transaction: Codable, Identifiable {
    let id: String
    let fromUserId: String
    let toUserId: String
    let amount: Decimal
    let alarmEventId: String?
    var stripePaymentId: String?
    var status: TransactionStatus
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case fromUserId = "from_user"
        case toUserId = "to_user"
        case amount
        case alarmEventId = "alarm_event_id"
        case stripePaymentId = "stripe_payment_id"
        case status
        case createdAt = "created_at"
    }
}

enum TransactionStatus: String, Codable {
    case pending
    case processing
    case completed
    case failed
    case refunded
}
